# Migrations of the database

This folder holds the schema of the app's SQLite database and its migrations. The OCaml backend applies the migrations at start (`backend/migrate`). The Prisma CLI only writes and checks them: there is no Prisma client, and the production image has no Node and no Prisma.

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

The start stops, before any change, when:

- the file of an applied migration changed (its checksum differs);
- the database has a migration that the backend does not have, such as after a rollback to an older build;
- `_prisma_migrations` holds a failed migration that nobody resolved.

Never edit a migration that a database has applied. Write a new one. Omit generated
headings that merely restate the SQL when preparing a new migration.

## Change the schema

Levon Alexanian is the migration owner for the schema and parallel build. Implementers can
propose schema changes in their PRs. The migration owner coordinates the order and is the
only person who lands migration changes.

1. Edit `schema.prisma`.
2. Generate the migration on a disposable, migrated database with
   `make db-new NAME=<name> DB_PATH=/tmp/<scratch>/league.db`.
3. Inspect the DDL and carry over hand-written CHECKs, partial indexes, triggers and
   `WITHOUT ROWID` when a table is rebuilt. The init migration's placeholder `Team` table
   needs to be empty because it lacks the metadata required by the league migration.
   `make db-migrate` detects a populated placeholder and asks for a mapping from the
   Character Guide or a rebuild of a disposable database.
4. Run `make db-fresh` and inspect any schema differences. Column, default, and foreign-key
   changes can affect the snapshot alongside changes to hand-written constraints.
   Generate the snapshot into a scratch file, inspect the diff for any constraints that need
   to be carried over, and copy the reviewed output to `prisma/constraints.expected.sql`.
   Rerun `make check` and verify the same migrations with backend startup.

```sh
DB_PATH=/tmp/<scratch>/league.db node prisma/check-constraints.mjs --print > /tmp/<scratch>/constraints.sql
diff -u prisma/constraints.expected.sql /tmp/<scratch>/constraints.sql
```

Before upgrading a populated database, resolve existing `EXPIRING` contracts without an end
year using the approved contract terms. The new constraint rejects those rows until they
have an end year.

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
asset keyed by original franchise, year and round. Assets for 2029–31 are tradable during
the committee even though those drafts are outside the simulation. For a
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
12 picks. Set `completedAt` after the last pick. Reset and undo follow the audit rules below.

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
  marks the listing `SIGNED`. `SIGNED` and `WITHDRAWN` rows retain the listing history.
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
  single game per season, stage and day. Set the next stage's start after the previous
  stage's last game. Final games have two unequal scores. Public standings derive from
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

The frontend renders placeholders for unfilled slots using the slot vocabulary. Insert the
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

Write one `LeagueTransaction` per office mutation and one `SIM_RUN` per simulation
request, including an interrupted run that committed some games. Use `simDay = 0` in
the preseason, the elapsed regular season day during regular play, and add elapsed
play-in and playoff days during the postseason. Use the ending committed sim day for a
run. `LeagueTransactionTeam` links all involved teams, including every party in a trade.
The public feed shows active entries with `isPublic` set and joins teams through that
table. Keep tactics, staff edits, pending bids and rollback audit private. Store the
operator's reason or note in `actorNote` and meaningful before/after JSON for mutations.
For undo, append a compensating entry with `revertsId`. Keep both entries.

### Snapshots and rollback

For every sim run and destructive admin action, serialize writes, take a consistent SQLite
snapshot before the mutation (using the backup API or `VACUUM INTO`), and durably store
it under a unique relative path or storage key in `LeagueTransaction.snapshotFile`.
Commit that reference with the mutation. Capture a pre-restore snapshot for rollback itself.
Keep snapshot keys and audit diffs private. Store entity identifiers and labels needed for
historical display in audit JSON, since live foreign-key targets may disappear.

The service retains the 16 newest snapshots by default. Set `SNAPSHOT_LIMIT` to change
the count. Pruning clears the older audit row's snapshot reference and removes the file.
A NULL reference means the row has no available rollback target.

To roll back to an entry, restore its **pre-action** snapshot. With live writes paused, save
the live audit entries and their team links, stage the target snapshot as a candidate DB,
and verify its migration versions. Preserve the audit rows and active flags already present
in the snapshot. Re-insert every later entry and team link with its original ID, timestamps,
diffs and snapshot key. Populate live entity FKs only for targets present in the restored
state. Insert a new private `ROLLBACK` entry with `revertsId` pointing to the target and
`snapshotFile` pointing to the pre-restore snapshot. Mark the replayed rows
`rolledBackById` in the same candidate transaction. Skip those rows in the public feed, keep
them in the private audit log, and display which entries will be discarded before confirming.
Check integrity and foreign keys before publishing the candidate, then reopen connections on
the restored database. A failed candidate leaves the live DB unchanged.

Enable SQLite foreign keys on every writer connection. The service owns cross-row rules
such as roster membership and contract consistency, allowed bids, pick resolutions,
expansion eligibility and alternation, bracket progression, and game box-score membership.
