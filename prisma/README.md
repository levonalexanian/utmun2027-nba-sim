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

At each start, in one `BEGIN IMMEDIATE` transaction, the backend applies each migration that the database lacks and records it in Prisma's own table `_prisma_migrations`. It uses the same columns, checksum (the SHA-256 of `migration.sql`) and timestamps (Unix milliseconds) as `prisma migrate deploy`. So `prisma migrate status` tells the truth about a database that the app migrated.

The start stops, before any change, when:

- the file of an applied migration changed (its checksum differs);
- the database has a migration that the backend does not have, such as after a rollback to an older build;
- `_prisma_migrations` holds a failed migration that nobody resolved.

Never edit a migration that a database has applied. Write a new one.

## Change the schema

From the root of the repository:

1. Change `schema.prisma`.
2. Write the migration: `make db-new NAME=<what_it_does>`. Prisma names its folder `<YYYYMMDDHHMMSS>_<what_it_does>`, and applies it to the local database.
3. Read the new `migration.sql`.
4. Write the queries that use the change in the backend. Table and column names match the model and field names, such as `"Team"."abbreviation"`.

The league migration adds SQLite checks and partial indexes to the generated SQL. Prisma
cannot represent these checks. When a later migration rebuilds a table, carry over its
checks, partial indexes, and `WITHOUT ROWID` on tables keyed by a required foreign ID or
singleton ID. The init migration had a placeholder team table. If it contains hand-entered
rows, export them before resetting the database. The league migration requires team metadata
and will fail on those rows.

## League data model

- `Team` uses the committee's alignment. `SimSeason.startYear` is the first calendar year in a
  season label. `LeagueSettings` uses ID 1 and records the active season, phase, deadline, caps,
  roster limits, and popularity. Update popularity and insert a `PopularityLog` entry together.
- `OpeningRosterSpot` is the opening snapshot, in rotation order with the first five marked as
  starters. `RosterSpot` and `PlayerContract` hold current membership and terms, one of each per
  player. A current roster spot can have no assigned rotation order or target minutes. Moving a
  player changes their roster spot while retaining the contract. Releasing a player removes that
  spot and clears their salary cost. An active or expiring contract has a positive cost and a
  starting season year. Its optional ending season year is inclusive.
- `PlayerRating` holds six dimensions and an overall score from 1 to 99. `HistoricalSeasonStat`
  holds real regular-season totals, with a `TOT` row and splits for multi-team seasons. Simulated
  stats come from `BoxScoreLine`. Aggregate per-player and per-team with season and stage filters,
  and use the team recorded on the game line for trades during the season.
- `TeamTactics` and `TeamStaff` are current, per-team settings. Neutral values are pace and
  three-point emphasis 0 (each ranges −2 to +2), balanced defense, load management 0 (ranges 0
  to 2), and staff quality 5 (ranges 0 to 10). Target minutes live on the roster. Development
  and nutrition plans are text. As initial sim bounds, cap each tactic's effect at about 2
  possessions per 100, cap staff quality's direct effect on team efficiency at 2 points per
  100, and limit load management and nutrition's combined injury-risk reduction to 25% of
  baseline. The sim engine owns the coefficients.
- `Game` uses a positive, stage-local day index and stores a signed 64-bit RNG seed.
  A final game has two unequal scores. Regular-season wins derive from final
  `REGULAR_SEASON` games. `SeasonTeam` stores the seeds fixed at postseason qualification and
  the lottery order from 1 to 16 where applicable. Use six `PLAY_IN` games with season-unique
  slots (`E-7-8`, `E-9-10`, `E-8-SEED` and their `W-` equivalents).
  `PlayoffSeries` identifies each matchup by a season-unique slot, round and optional conference.
  Use game numbers 1–7 per series. `Injury.gamesRemaining` is decremented after games missed,
  including after a player changes teams. Zero means the absence has ended.
- A `DraftPick` identifies one original franchise, round and draft year. A used pick references
  a prospect in that draft year, with an optional morale boost. `FreeAgent` is one unrestricted
  listing per player and destination season. No `FreeAgentAllowedTeam` rows means the league can
  bid. Bid attempts are numbered 1 and 2 per team and listing, and at most one bid is approved.
  A new season can list the same player again.
- `TradeParticipant` records two or three signatories and `TradeAsset` points from one
  participant's team to another, with exactly one player or pick. All participants must sign
  before dais approval. Approve or revert trades, bids, draft selections, and other
  state changes atomically with a `LeagueTransaction`. Write before and after JSON for reversible
  edits and link undo entries through `revertsId`. Keep asset rows after a decision.
- `ExpansionProtection` holds slots 1–8 for each legacy team. One player can be selected from a
  legacy team per expansion draft. `ExpansionDraft.firstTeamId` records the coin toss result
  and pick numbers 1–24 establish the sequence.

Enable SQLite foreign keys for every writer connection. Service transactions validate the
rules that span rows or depend on current settings. These include trade signatures, deadline
and ownership, team payroll and roster size, allowed bidders, draft protection resolutions,
expansion eligibility and alternation, schedule and bracket progression, and whether box scores
belong to one of the teams in the game. The same transaction writes the resulting state and log.

## Check a database

`make db-status` lists the migrations that the local database has and lacks. Use
`make db-seed` and `make seed-check` to load and validate opening data.
