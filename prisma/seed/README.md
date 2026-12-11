# Seed the opening league

From the repo root, with the pinned Node and Prisma installed:

| Command | Result |
| --- | --- |
| `make db-migrate` | Apply pending migrations to the local SQLite database. |
| `make db-seed` | Apply seed SQL to an already migrated database. |
| `make db-fresh` | Reset the local database, apply all migrations, then seed. This deletes the database's existing contents. |
| `make seed-check` | Verify the seed on a database before expansion or any committee activity. |
| `make seed-check SEED_CHECK_MODE=full` | Require all 450 exact opening roster assignments even with only the reference file present. |

All commands use `DB_PATH`, which defaults to `prisma/dev.db` under the checkout. The seed
runner uses the pinned Node's built-in SQLite driver with foreign keys enabled, a single
transaction, and errors identifying the file and statement. It applies `00_league.sql` first,
then the directories below in table order. Files in each directory run in case-sensitive
lexicographic filename order. Use UTF-8, an explicit column list for each insert, and a
semicolon between statements. Each statement starts with `INSERT` or `WITH` for an insert.
The runner owns the transaction.

Use scalar subqueries for required IDs, with team abbreviations, player slugs or season
start years as lookup keys. Use a targeted `ON CONFLICT (<natural key>) DO NOTHING` so reruns
retain the rows already loaded and ordinary constraint errors stay visible. If mutable rows
depend on a seed snapshot, gate the mutable inserts on the absence of that snapshot and
insert the snapshot last. The LeBron file shows this pattern for his assignment and
contract. To apply revised seed values to a local database, rebuild it with `make db-fresh`.

| Path | Contents |
| --- | --- |
| [`00_league.sql`](00_league.sql) | The Character Guide's 32 teams, with `MIN` in East/Central, `SEA` in West/Northwest and `LVA` in West/Pacific. Team colors are optional `#RRGGBB` strings. The seed creates 2026–27 through 2028–29, neutral tactics and staff, and the 2026 expansion draft. |
| [`players/<slug>.sql`](players/lebron-james.sql) | One file for each of the 450 opening players. Insert the bio, real stats, ratings, contract, current roster spot, and opening roster snapshot. |
| [`draft-picks/<TEAM>.sql`](draft-picks/LAL.sql) | One uppercase abbreviation per original franchise. Seed the assets originating with it and resolve their owners by abbreviation. |
| `prospects/<slug>.sql` | One file per real 2026 prospect. Insert the player, contract, ratings, and prospect row. |
| `free-agents/<slug>.sql` | One file per opening unrestricted free agent. Insert the player, contract, ratings, real stats if present, and free-agency listing. |

The opening cap is **45** units per team, the individual maximum is **4**, the roster
range is **12–15**, and popularity starts at **50**. These are editable starting values.
The current season starts in `EXPANSION_DRAFT` and the trade deadline flag is open.
Seattle and Las Vegas start with zero players.

With just the LeBron player file, the default check verifies the reference dataset,
including the 32 teams, LeBron's five seasons and opening Lakers assignment, and the 12
original Lakers pick assets. Adding a second opening-player file activates full validation.
Full mode requires each legacy team's exact 15 players from
[the Character Guide roster manifest](opening-rosters.tsv). Both modes check unique
membership, expansion teams' empty opening rosters, contracts, salary tiers, stat splits,
rating formulas, and SQLite integrity. The schema also enforces primary and foreign keys.

## Player files

Use lowercase ASCII slugs. Normalize to NFKD, lowercase, remove combining marks, periods,
and straight or curly apostrophes, then replace each run of remaining non-alphanumeric
characters with one hyphen and trim hyphens. Keep suffixes such as `-jr`, `-sr`, and
`-iii`. Examples include `lebron-james`, `jaime-jaquez-jr`, `luka-doncic`,
`deaaron-fox`, and `aj-lawson`. Use the roster manifest's slugs for opening players
even when a source spells the display name differently. Preserve the real display name
and accents in `Player.name`. For new slug collisions append the four-digit birth year,
then append the NBA player ID if the collision remains. The manifest's existing slugs stay
stable. Use the official NBA numeric ID when available. One person has one `Player` row and
one seed file across all three person directories.

Use positions `PG`, `SG`, `SF`, `PF`, and `C`. Store height in whole inches, weight in
pounds, birth date as YYYY-MM-DD, completed NBA seasons through 2025–26 in `yearsPro`, and
the opening jersey as text (`'00'` remains distinct from `'0'`). Use `college` for a
college and `previousTeam` for the club or school last attended before entering the NBA.
Use `NULL` for unknown or inapplicable fields. The draft pick number is the overall number.
An undrafted player has no `draftPickNumber`.

Seed an `ACTIVE` contract starting in 2026 at `Player.openingSalaryCost` for each opening
roster player. Keep end year empty unless the committee has specified one. For each team,
assign distinct rotation orders 1–15 in the team’s planned depth chart. Orders 1–5 are the
five starters and orders 6–15 are reserves. Team file authors should agree on a single order
for their 15 players. Slot 1 on LAL is LeBron in the reference. Copy the initial order and
starter flag into both roster tables. Optional `RosterSpot.targetMinutes` is a per-game
integer from 0 to 48. A missing target lets the sim allocate minutes.

### Historical statistics

Use regular-season **totals** for all appearances in the 2021–22 to 2025–26 window.
`seasonYear` is the first year (2021–2025), and `minutes` is total whole minutes rounded to
the nearest minute. Use `games`/GP, `starts`/GS, `minutes`/MIN, `points`/PTS,
`rebounds`/REB, `offensiveRebounds`/OREB, `defensiveRebounds`/DREB, `assists`/AST,
`steals`/STL, `blocks`/BLK, `turnovers`/TOV, `fouls`/PF, `fieldGoalsMade`/FGM,
`fieldGoalsAttempted`/FGA, `threesMade`/3PM, `threesAttempted`/3PA,
`freeThrowsMade`/FTM, and `freeThrowsAttempted`/FTA. Optional TS%, eFG%, and USG%
are fractions (37.6% is `0.376`). PER, WS, BPM and VORP use the source's usual units.
Leave missing advanced data `NULL`.

For a single-team season, write one row. For multiple teams, write one row per team
plus one aggregate with `teamCode = 'TOT'` and `teamId = NULL`. Normalize provider team
aliases to the league abbreviations, for example `BRK` → `BKN`, `CHO` → `CHA`,
and `PHO` → `PHX`. Normalize provider aggregate codes such as `2TM` and `3TM` to
`TOT`. Use the source's reported aggregate counts across team splits. Use `TOT`
only once for rating inputs, so season totals and team splits count the same games
once. Historical affiliations follow real NBA games. The opening assignment follows the
Character Guide.

For players with no NBA regular-season appearances in the window, omit historical rows and
record the reason and a supporting source URL in `Player.noHistoryReason`. This includes
prospects and opening players who have yet to appear in an NBA game. Use the projection
below. Never create zero-game or estimated NBA stats rows.

### Opening salary tiers

Use the player's reported 2025–26 base salary in whole USD. Prefer a contract salary table
such as SalarySwish, Spotrac, or HoopsHype, keeping the source with the data review. Add
distinct 2025–26 base amounts paid on separate contracts when the source gives separate
amounts. A trade transfers the balance of the same contract, so count it once. Leave out
bonuses and cap-only adjustments. Use `salary2025Usd = NULL` and cost 1 when the player had
no NBA salary or no verified amount is available.

| Real 2025–26 base salary | Opening cost |
| --- | ---: |
| `NULL` or $0 to $4,999,999 | 1 |
| $5,000,000 to $14,999,999 | 2 |
| $15,000,000 to $29,999,999 | 3 |
| $30,000,000 and above | 4 |

`Player.openingSalaryCost` is the historical committee baseline. After a signing, the
current cap charge comes from `PlayerContract.salaryCost` and must fit the then-current
individual maximum and team cap.

### Ratings

The executable formulas are in [`ratings.mjs`](ratings.mjs). Use 2021–22 through 2025–26
season weights **0.2, 0.4, 0.6, 0.8, 1.0**. Select one total per season, `TOT` if the
player played for multiple teams. Missing seasons contribute no weight. Let `W(field)`
be the sum of each season's total for that field multiplied by its weight. Use:

- `R(field, prior) = (36 × W(field) + 300 × prior) / (W(MIN) + 300)`
- `TS = (W(PTS) + 112) / (2 × (W(FGA) + 0.44 × W(FTA) + 100))`
- `3P = (W(3PM) + 35) / (W(3PA) + 100)`
- `FT = (W(FTM) + 37.5) / (W(FTA) + 50)`
- `A` = the weighted mean of `min(GP / 82, 1)` over seasons played.

For each dimension, round to the nearest integer (halves up), then clamp to 1–99.
Apply the same rule to overall, using the rounded and clamped dimensions.

| Dimension | Formula |
| --- | --- |
| Offense | `50 + 1.5 × (R(PTS, 14) − 12) + 125 × (TS − 0.53)` |
| Defense | `45 + 13 × R(STL, 1) + 11 × R(BLK, 0.55) + 1.25 × R(DREB, 4.3)` |
| Shooting | `48 + 155 × (3P − 0.30) + 80 × (FT − 0.65) + 2.5 × min(R(3PA, 3.5), 12)` |
| Playmaking | `48 + 6 × R(AST, 2.8) − 2.5 × R(TOV, 1.75)` |
| Rebounding | `32 + 4 × R(OREB, 1.2) + 4.8 × R(DREB, 4.3)` |
| Durability | `35 + 65 × A` |
| Overall | `0.29 × offense + 0.20 × defense + 0.17 × shooting + 0.17 × playmaking + 0.12 × rebounding + 0.05 × durability` |

Set `basis = 'NBA_STATS'` when historical stats exist. The defense dimension is a box-score
proxy. For a player with no NBA history, set `basis = 'PROJECTION'` and start with these
primary-position values. Durability is 70. Use the same overall formula.

| Position | Offense | Defense | Shooting | Playmaking | Rebounding |
| --- | ---: | ---: | ---: | ---: | ---: |
| PG | 58 | 54 | 61 | 66 | 43 |
| SG | 59 | 55 | 63 | 55 | 46 |
| SF | 58 | 58 | 58 | 54 | 52 |
| PF | 56 | 61 | 53 | 49 | 61 |
| C | 55 | 64 | 44 | 47 | 66 |

For prospects with a sourced `scoutingRank`, add `max(0, 15 − floor((rank − 1) / 4))`
to the five skill dimensions before clamping. A missing rank adds zero.

## Draft-pick files

Use one row for each original team/year/round asset, including ones owned by a different
franchise. For example, put a 2029 LAL first owed to Dallas in `LAL.sql` with
`originalTeamId` looked up by `LAL` and `ownerTeamId` by `DAL`. Use 2026 through 2031
from the Character Guide. The published 2026 order uses `originalPickNumber`. Dais
allocation sets `pickNumber` when the actual committee order is set with expansion
teams included. Future drafts use `pickNumber` when the committee determines the order.

Use `AVAILABLE` for a known owner. Use `UNRESOLVED` for outstanding protections,
swaps or pooled claims, keep the provisional owner if one is known, and store the guide's
conditions in `protectionNotes`. Note the other original picks by team/year/round. An
unowned contingent asset uses `NULL` for now. The dais assigns the owner and fills
`resolvedAt` and `resolutionNotes` when resolving the claim. Reserve `FORFEITED` for an
extinguished asset. A numbered asset can be selected once, after which its status is
`USED` and it references `selectedProspectId`. Expansion picks start unnumbered. Published
numbers are historical reference values, including those for assets held by another team.

## Prospect and free-agent files

A `prospects/<slug>.sql` file inserts `Player`, `PlayerRating`, a contract with
`status = 'UNSIGNED'` and no salary, and `DraftProspect` keyed by player ID with
`draftYear = 2026`. Real class membership and scouting facts come from published sources.
Keep real-world draft outcomes out of the committee selection fields. Enter a sourced
pre-draft scouting rank where available. Leave the player's individual draft pick number
unset until they are drafted in committee.

A `free-agents/<slug>.sql` file inserts the same bio, stat and rating records as a player
file, a contract with `status = 'FREE_AGENT'` and no salary, and a `FreeAgent` listing for
`SimSeason.startYear = 2026` with `status = 'AVAILABLE'`. Add
`FreeAgentAllowedTeam` rows only if an eligibility list is specified. An empty list lets all
teams bid. Both pools start unrostered. The API creates actual bids and signings during play.

## Reference sources

LeBron's profile, totals, advanced stats, and base salary are sourced below. His opening
Lakers assignment follows the Character Guide. [NBA player profile](https://www.nba.com/stats/player/2544),
[LakerStats regular-season totals](https://www.lakerstats.com/player-stats-bio/?pname=lebron_james),
[Basketball-Reference advanced stats](https://www.basketball-reference.com/players/j/jamesle01.html),
[official 2025–26 season review](https://cdn.nba.com/manage/2026/10/2026-27-NBA-Guide_v2.pdf#page=14),
[SalarySwish contract](https://www.salaryswish.com/players/lebron-james).

The Lakers asset file follows Rob Pelinka's table in the Character Guide. The league's
published order identifies Golden State as the owner of the Lakers' original 2026 second.
[NBA Communications draft order](https://pr.nba.com/2026-nba-draft-lottery-results/).
