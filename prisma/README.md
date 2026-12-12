# Migrations of the database

This folder holds the schema of the app's SQLite database and its migrations. The OCaml backend applies the migrations at start (`backend/migrate`). The Prisma CLI generates, deploys and checks migrations locally and in CI. Production uses the backend without Node or a Prisma client.

| Path | What |
| --- | --- |
| `schema.prisma` | The source of truth of the schema. |
| `migrations/<name>/migration.sql` | One migration each, applied in name order. `prisma migrate dev` writes them. |
| `migrations/migration_lock.toml` | Prisma's record of the provider. |
| `prisma.config.ts` | The settings of the CLI: `DATABASE_URL`. |
| `package.json`, `package-lock.json` | The pinned Prisma CLI. |
| [`seed/`](seed/README.md) | Opening league data and conventions for writing seed files. |

## How the backend applies the migrations

At each start, in one `BEGIN IMMEDIATE` transaction, the backend applies each migration that the database lacks and records it in Prisma's own table `_prisma_migrations`. It uses the same columns, checksum (the SHA-256 of `migration.sql`) and timestamps (Unix milliseconds) as `prisma migrate deploy`. `prisma migrate status` checks the recorded migration history. Backend startup also compares the applied checksums with the migration files.

Startup checks existing migration history before switching to WAL and checks it again inside the transaction. It stops before applying schema or league changes when

- the file of an applied migration changed (its checksum differs);
- the database has a migration that the backend does not have, such as after a rollback to an older build;
- `_prisma_migrations` holds a failed migration that nobody resolved.

Never edit a migration that a database has applied. Write a new one. Omit generated
headings that merely restate the SQL when preparing a new migration.

## Change the schema

Levon Alexanian is the migration owner for the schema and parallel build. Implementers can
propose schema changes in their PRs. The migration owner coordinates the order and is the
only person who lands migration changes.

1. Edit `schema.prisma`. Generate the migration on a disposable database. Use an absolute
   `DB_PATH` without a question mark, which SQLite URLs interpret as a query delimiter.
2. Review the generated SQL. Preserve hand-written checks, custom collations, deferred foreign
   keys, partial indexes, triggers, sequences and `WITHOUT ROWID` during rebuilds.
3. Deploy the reviewed files to a **different, empty** scratch path. The database used by
   `db-new` already has the original generated SQL. Inspect the snapshot diff before copying
   the new output to `prisma/constraints.expected.sql`.
4. Run `make db-fresh`, the Prisma tests and `make check` to verify both migration paths.

```sh
scratch=$(mktemp -d /tmp/nba-migrate.XXXXXXXX)
make db-new NAME=add_players DB_PATH="$scratch/generate.db"
```

After editing the SQL, run

```sh
export DB_PATH="$scratch/review.db"
make db-migrate
node prisma/check-constraints.mjs --print > "$scratch/constraints.sql"
diff -u prisma/constraints.expected.sql "$scratch/constraints.sql"
```

### Upgrade a populated database

Stop writers and back up the database and private checkpoints first. Run `make db-migrate`
on a disposable copy before deploying a backend upgrade. The Make target checks legacy
rows and rehearses pending SQL on a private temporary copy. Use enough temporary space
for a second database. Direct Prisma commands bypass that preflight. The backend wraps
the entire upgrade in one transaction.

- The init migration's placeholder `Team` table must be empty. Export its rows, migrate an
  empty placeholder and reimport the teams with Character Guide metadata. Adding columns
  in place cannot work because the historical migration copies only IDs and names.
  For disposable data, move the old dev database aside and run
  `make db-fresh DB_PATH="$scratch/league.db"` in a fresh scratch directory.
- Before the office audit migration, review flagged public event IDs. Set `isPublic=0`
  on confirmed pending or rejected trades, bid submissions, listing closures, postseason
  reveals and manual snapshots. Preserve visibility on genuine approvals and listings.
- Confirm the approved end years of `EXPIRING` contracts and correct any injury linked to
  a different season's game. Expansion timestamps must be parseable dates or integer
  milliseconds. Correct invalid historical splits, shooting percentages and draft positions
  from their sources before retrying.
- The historical office migration can lose counters for deleted bids or transactions.
  If preflight reports lost IDs, keep the original offline. Upgrade a **copy** with the backend
  in isolation, before allowing writes. Restore each affected `sqlite_sequence.seq` to the
  greater of its backed-up and upgraded values, inserting an absent counter if necessary.
  Verify both counters, `PRAGMA integrity_check` and `PRAGMA foreign_key_check` before use.
  The corrective migration recovers known bid IDs from audit payloads. Deleted IDs without
  evidence require a pre-upgrade backup.

## Season and draft state

`LeagueSettings` is the singleton for the current season pointer, roster limits, and league
popularity. `SimSeason.startYear` is the first year in the label. Each season owns its phase,
cap, individual maximum, regular season day, and trade deadline flag. On rollover, the
incoming season uses its stored salary limits and the completed season stays available to
readers. Update popularity with a `PopularityLog`.

- 2026 starts in `EXPANSION_DRAFT`, followed by `DRAFT`, `REGULAR_SEASON`, `PLAY_IN`,
  `PLAYOFFS`, and `COMPLETE`. In the draft phase, the dais sets the SEA and LVJ slots
  on the draft board while preserving the relative published order of the 30 existing franchises.
- 2027 and 2028 begin with `OFFSEASON`, `DRAFT_LOTTERY`, `DRAFT`, and `FREE_AGENCY`
  before the regular season. The seeded lottery draws four slots from the 16 eligible teams.
  Sort the remaining eligible teams by the prior season's regular-season record using the committee tiebreakers.

`DraftClass.draftYear` identifies the 2026, 2027 and 2028 prospect pools. A pick is a tradable
asset keyed by original franchise, year and round. Only `AVAILABLE` assets with a known owner are tradable. The committee ends in 2028,
so unresolved 2029–31 rights stay blocked under the active-draft resolution workflow. For a
committee draft year Y, the corresponding session is the `SimSeason` with `startYear = Y`. A used
pick references a prospect from that class and may carry a temporary morale boost.
`SeasonTeam.lotteryOrder` belongs to the incoming season Y and the original franchise,
even when another team owns that pick. `lotteryWeight` is the integer draw weight used to
calculate the initial odds for the top-four lottery. A zero weight can represent a team
eligible for the remaining slots only.

During the 2027 and 2028 lottery phases, write actual slots 1–16 to `SeasonTeam.lotteryOrder` and set `lotteryRevealedCount = 0`
when the result is ready. The count increments from 0 to 16, revealing order 16 down to 1.
Non-admin result payloads omit the order and any other fields that would expose a hidden slot.
The office sees the complete result.

`ExpansionDraft.firstTeamId` records the coin toss. Write `protectionsLockedAt` after
validating all 30 teams' protected slots 1–8 and at least one eligible unprotected player
per team. The office can make picks while locked and incomplete. Each original team can
lose one player. SEA and LVJ alternate starting with the coin toss winner until each has
12 picks. Set `completedAt` after the last pick. Store lock and completion times as Unix milliseconds. Reset and undo follow the audit rules below.

## Rosters and games

- `OpeningRosterSpot` is the opening snapshot. Current membership lives in `RosterSpot`.
  Every rostered player has one `PlayerContract` with a positive cost, a starting season,
  and an optional inclusive end season. A trade changes the roster membership and retains
  the terms. A release removes both current rows and opens or reopens a free-agent listing.
  Its `PLAYER_RELEASED` entry includes the listing in `after`. The standalone listing action
  writes `FREE_AGENT_LISTED`.
- `FreeAgent` is a seasonal unrestricted listing for an unrostered player with no contract.
  If an expiring player enters the pool, the office ends the contract and removes the
  roster spot in that transaction. Awarding a bid creates the contract and roster spot and
  marks the listing `SIGNED`. A single row holds the latest state for that player and season.
  Reopening replaces the status, notes and allowed teams on the same ID. Prior rounds
  are available through the bids and audit log.
  An empty allowed-team list means the league can bid. Within each listing round, SQLite keeps
  attempts 1 and 2 unique per team and allows one winning bid. `FreeAgent.bidRound` identifies
  the current round and `FreeAgentBid.bidRound` identifies the round of each bid. Reopening a
  listing advances the round and withdraws prior pending bids. The API counts attempts across
  all rounds toward the team's two-bid allowance for that player in the season. Winners stay in
  the audit history. A new season can list the same player again.
- `RosterSpot.rotationOrder` and `targetMinutes` can be empty. Uniqueness checks each
  SQLite update immediately. Swap or reorder by first setting affected orders to NULL,
  then applying the final orders and starter flags in one transaction. Target minutes
  range from 0 to 48.
- `TeamTactics` has pace and three-point emphasis −2 to +2, a defensive focus, load
  management 0–2, and a development plan of `BALANCED`, `SHOOTING`, `PLAYMAKING`,
  `DEFENSE`, or `REBOUNDING`. Staff quality is 0–10, with neutral value 5. Keep staff
  and tactic effects small. Use roughly ±2 possessions per 100 for pace, at most 2
  efficiency points per 100 for staff quality, and at most a 25% injury-risk reduction
  for load management and nutrition combined. Staff plan text is public on team pages. Keep private Office notes in `actorNote`.
- `Game.day` is a positive stage-local index. Both team slots count toward a team's
  single game per season, stage and day. Each stage starts at day 1. Only the calendar and API add the
  preceding stage lengths, so play-in day 1 follows regular day 164 as calendar day 165. Final games have two unequal scores. Public standings derive from
  revealed final regular-season games. `SeasonTeam` stores postseason seeds.
- A `BoxScoreLine` identifies the player's team at the game. Write zero minutes and
  zero stats with a nonempty `dnpReason` for DNPs. Count only positive minutes toward
  appearances and played averages. Retain DNP rows for historic box scores. After a game
  is missed, decrement `Injury.gamesRemaining` even if the player has since changed teams.

## Bracket and projector reveal

Use play-in slots `E-7-8`, `E-9-10`, `E-8-SEED`, `W-7-8`, `W-9-10`, `W-8-SEED`.
Use these 15 season-unique playoff slots, with game numbers 1–7 in a best-of-seven series.

| Round | East | West | Feeds |
| --- | --- | --- | --- |
| First round | `E-1-8`, `E-4-5` | `W-1-8`, `W-4-5` | The two winners feed SF1 in that conference. |
| First round | `E-2-7`, `E-3-6` | `W-2-7`, `W-3-6` | The two winners feed SF2 in that conference. |
| Conference semifinals | `E-SF1`, `E-SF2` | `W-SF1`, `W-SF2` | Both winners feed the conference finals. |
| Conference finals | `E-CF` | `W-CF` | Both winners feed `FINALS`. |
| Finals | | | `FINALS`, with a NULL conference and home-court advantage based on regular-season record and tiebreakers. |

The API returns series with visible games. The frontend renders placeholders for unfilled
slots using the slot vocabulary. Insert the
`PlayoffSeries` rows for a new round once every series in the preceding round
has a winner. A downstream matchup requires both feeder winners to be public.
Set `Game.revealedAt` to release a final
postseason game and `PlayoffSeries.revealedAt` to release a series winner. Regular-season
finalization normally sets the reveal timestamp in the same transaction. Until an office reveal, projector and public
views hide scores, box scores, series wins and downstream participants that would reveal
the result. Filter derived results using the same visibility rules.

## Deterministic randomness

For algorithm version 1, initialize a new [SplitMix64 stream](https://prng.di.unimi.it/splitmix.c)
for each game or lottery. Use the reference unsigned 64-bit state, wrapping additions and
multiplications and logical right shifts. In OCaml, use `Int64` operations and
`shift_right_logical`. To sample a unit float, shift an output right by 11 bits and
divide by 2^53. Keep version 1 draw order fixed for replay.

Serialize key components as UTF-8 separated by literal `|`, with decimal integers and
uppercase team abbreviations. Hash with SHA-256, read the first seven bytes as an
unsigned big-endian integer, and mask to the low 53 bits. Use these keys.

| Event | Key components |
| --- | --- |
| Lottery | `nba-mun/v1\|lottery\|startYear\|seasonSeed` |
| Regular-season game | `nba-mun/v1\|game\|startYear\|seasonSeed\|regular\|day\|homeAbbr\|awayAbbr` |
| Play-in game | `nba-mun/v1\|game\|startYear\|seasonSeed\|play-in\|playInSlot` |
| Playoff game | `nba-mun/v1\|game\|startYear\|seasonSeed\|playoffs\|seriesSlot\|seriesGameNumber` |

Store the derived value on `Game.seed` at scheduling and on `SimSeason.lotterySeed` when
running a lottery. A rescheduled game keeps its stored seed. All persisted seeds are in
0–9007199254740991, exactly representable by JavaScript numbers, and can be read as OCaml
`Int64`. Full PRNG outputs stay internal. The 2026 seed 202627 yields lottery seed
7326101986014022 and first output `30a2cb484e5ed522` in hex. Day 1 with LAL home and BOS
away yields game seed 5201312226961292 and first output `35dc35a1b3d68523`.

## Trades, feed and audit

`TradeParticipant` records two or three teams. Each confirms a signature on the paper
JPD via an office checkbox that sets `signedAt`. Require all signatures for approval.
Each `TradeAsset` references the sender and recipient participants and carries one player
or pick. Validate current ownership, budget, roster limits and deadline in the same
transaction as the decision and audit entry. Record dais override reasons and retain
asset rows after decisions.

Each office mutation has a primary `LeagueTransaction`. A simulation request writes a
`SIM_RUN`, including an interrupted run that committed games. Simulations and postseason
reveals may also publish one `INJURY_EDIT` per newly disclosed injury. Each notice points
to the primary entry through `after.sourceAuditId`. The office audit list omits these notices.

Ordinary edits record the pre-change public day, counting only revealed postseason days.
Rollback records the restored public day. Injury notices use the game's calendar day.
For a simulation, `simDay` records `throughDay`, which can precede the ending checkpoint
in `after.day` when the batch ends on idle days.

`LeagueTransactionTeam` links every involved team. As in [Feed.entries](../backend/api/feed.ml),
the public feed requires `isPublic`, no `rolledBackById` and no active reversal targeting
the entry via `revertsId`. Generated injury notices also require an active source.
Keep tactics, staff edits, pending bids, rollback and before/after JSON private.
`actorNote` is a separate optional private note. Action reasons may appear in summaries,
including public trade override reasons. Snapshot and rollback summaries are private.

### Snapshots and rollback

The server stores private pre-action SQLite checkpoints under unique `snapshotFile` keys.
It keeps the latest active reversible change for Undo separately from the newest
`SNAPSHOT_LIMIT` checkpoints (default 16) across `SNAPSHOT_CREATED`, `SIM_RUN`, `PHASE_CHANGE`,
`SETTINGS_EDIT`, `DRAFT_RESET` and `ROLLBACK`. A second ordinary edit can retire the first
immediately. Pruning clears the key and removes the file while preserving the audit row.
See the [API recovery guide](../docs/api.md#audit-snapshots-and-recovery).

Preview lists the entries a restore would discard or reactivate. With writes serialized,
the service takes a rescue checkpoint, upgrades a private copy of the target if needed,
attaches it to the live database and validates the schema. Inside one live transaction it
restores the selected state tables, updates season columns and reconciles audit references.
The live audit rows and team links remain. A private `ROLLBACK` points to the target via
`revertsId` and to the rescue checkpoint via `snapshotFile`. Newly discarded rows reference
the rollback in `rolledBackById`. Earlier rows recover their checkpoint flags.

Review `state_tables`, the explicit `SimSeason` column list, audit link restoration and the
rollback tests in [the office implementation](../backend/api/office.ml) when changing
mutable schema. Retain historical labels and IDs in audit JSON if live entities can disappear.

Enable SQLite foreign keys on every writer connection. The service owns cross-row rules
such as roster membership and contract consistency, allowed bids, pick resolutions,
expansion eligibility and alternation, bracket progression, and game box-score membership.
