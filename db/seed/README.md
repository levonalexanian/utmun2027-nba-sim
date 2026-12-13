# Opening seed contract

Run from the repo root with the pinned tools. Use one SQL file per person.

```sh
scratch=$(mktemp -d /tmp/nba-seed.XXXXXXXX)
make db-fresh DB_PATH="$scratch/league.db"
make seed-check DB_PATH="$scratch/league.db" SEED_CHECK_MODE=partial TEAM=LAL
make seed-check DB_PATH="$scratch/league.db" SEED_CHECK_MODE=full
```

`db-fresh` builds a staged database, applies migrations with `migrate deploy`, loads the seeds
and replaces the explicit scratch DB only after schema and seed checks pass. Close and
checkpoint the existing database first. The command refuses `-wal`, `-shm` and `-journal`
sidecars. Use a fresh directory if the existing database is in use. Use an absolute
`.db` path under `/tmp`, the configured temporary directory (`RUNNER_TEMP` or `TMPDIR`),
or the project-level `local/conversations/<session_id>/`. With no explicit `DB_PATH` it
creates and cleans up its own scratch DB. `make check` uses that workflow
on a dedicated scratch DB. For incremental loads, `make db-seed DB_PATH=...` expects an already
migrated DB. A rerun retains records already present. Rebuild the scratch DB to verify revisions
or deletions. Use an opening database before any committee actions when running `seed-check`.

- **Partial** is the default and validates the files present and their loaded rows. `TEAM=XXX`
  scopes the person check to that team's opening roster and the pick check to picks originating
  with the team. Use the unscoped partial check for prospects and free agents.
- **Full** requires every opening player, all 12 picks per team for the six years 2026–31,
  each 2026 published pick number 1–60, at least 64 ranked prospects per class (2026, 2027,
  2028), and at least 32 opening free agents. Use the full check when those files are in place.

| File | What the author supplies |
| --- | --- |
| [`00_league.sql`](00_league.sql) | The guide's 32 teams, the three committee seasons and draft classes, settings, tactics, staff and the opening expansion draft. |
| [`opening-rosters.tsv`](opening-rosters.tsv) | Authoritative team, slug and opening rotation order for the 450 players in the Character Guide. SEA and LVJ open empty. |
| [`players/<slug>.sql`](players/lebron-james.sql) | One opening player's real bio, verified 2025–26 base salary when available, and historical stats. [Source review](players/SOURCES.md) |
| `prospects/<slug>.sql` | The same bio and history format plus one `DraftProspect` record with a class and rank. [Boards and source review](prospects/SOURCES.md) |
| `free-agents/<slug>.sql` | The same bio and history format. Directory membership lists this player as an opening free agent. [Eligibility and source review](free-agents/SOURCES.md) |
| [`draft-picks/<TEAM>.sql`](draft-picks/LAL.sql) | Pick assets originating with that team, including assets owed to other teams. [Numbering and source review](draft-picks/SOURCES.md) |

## SQL format

Use UTF-8 and `INSERT INTO "Table" ("column", ...) VALUES (...), (...);`. Each statement uses
explicit columns, plain decimal digits for integer fields, numeric literals for real fields, single-quoted strings, or `NULL`. Escape a string apostrophe
by doubling it, as in `'De''Aaron Fox'`. End each statement with a semicolon. `--` and
`/* ... */` comments are accepted. Keep existing SQL citations. Add new bio, stats, salary and eligibility sources
in the pool's `SOURCES.md` tables. Key player rows by name, free agents by slug, prospects by
2026 board rank or eligibility slug, and draft-pick terms by original abbreviation. The
generator reads those rows and URLs in SQL files outside the free-agent pool. Use
`Player.noHistoryReason` for a sourced explanation of missing history. Prose outside the
tables is excluded. Shared rankings and the published pick order are indexed by year.
The Character Guide defines opening assignments and committee pick terms.

Rebuild [sources.tsv](sources.tsv) with `make seed-sources > /tmp/nba-seed-sources.tsv`
and copy the reviewed output into place. Full mode compares every expected citation list,
including shared rows, and rejects orphaned keys. Partial mode checks the selected files
and their shared references. These checks compare citations without fetching the pages.
The [audit sample](audit-sample.tsv) preserves the URLs recorded in `f50718d`.
The loader owns IDs, joins, conflict handling, the transaction and derived records.

Each person file requires exactly one `Player` row whose `slug` matches the filename. Use
`HistoricalSeasonStat` rows in the same file for that player's stats. Each file in `prospects/`
also requires one `DraftProspect` row. The loader assigns the related rows to the file's player.
A person file can write only these facts. The loader fills `playerId`, resolves `teamId` from the
historical `teamCode`, computes `Player.openingSalaryCost` and `PlayerRating`, and creates the
opening assignment or free-agent listing where appropriate.

## Player bio and opening assignment

Use the manifest slug for opening players. Slugs are limited to 80 ASCII bytes. For new slugs, normalize to NFKD, lowercase and remove
combining marks, periods, and straight or curly apostrophes. Transliterate the letters below,
replace each run of remaining non-ASCII-alphanumeric characters with a hyphen and trim hyphens.

| Letter | ASCII |
| --- | --- |
| đ | d |
| ø | o |
| ł | l |
| ß | ss |
| ı | i |
| æ | ae |
| œ | oe |

Keep suffixes such as `-jr`, `-sr` and `-iii`. Preserve accents and spelling in `Player.name`.
On a new slug collision, append the four-digit birth year, then the NBA player ID if needed.
A person has one file across `players/`, `prospects/` and `free-agents/`. Public profiles
use `/players/:slug`.

`Player` requires `slug`, `name` and `position`. Positions are `PG`, `SG`, `SF`, `PF`
and `C`; `secondaryPosition` is optional. Anyone with historical stats also requires the
official numeric `nbaPlayerId`, `birthDate` in YYYY-MM-DD, `heightInches` and `weightLbs`
in whole units. Optional fields are `country`, `college`, `previousTeam` (last club or school
before the NBA), `draftYear`, `draftPickNumber` (overall; empty for undrafted),
`yearsPro` (completed NBA seasons through 2025–26), `jerseyNumber` (text, preserving `'00'`),
`salary2025Usd` and `noHistoryReason`. Omit an unknown `yearsPro` to use the default of 0.
Other optional fields accept `NULL`. Record the last college program played for in `college`,
and the last team or school played for before the first regular-season NBA roster stint in
`previousTeam`. Count only seasons with an NBA regular-season appearance toward `yearsPro`.

The loader takes team and order from the manifest. Slots 1–5 start and slots 6–15 are reserves.
The order uses 2025–26 players who started at least half their appearances and logged at least 10 starts
first, then NBA regular-season total minutes, then games started, then slug. Players who missed
the whole season sort after players with minutes. Season totals cover all real teams a player
appeared for. The pinned NBA totals and ESPN starting lineups are the rotation authority.
T.J. McConnell precedes Kobe Brown on the Indiana roster because the pinned totals are 963
and 962 minutes respectively. Exclude ESPN game `401809839`, the Spurs–Knicks NBA Cup final.
Keep the Cup semifinals.
[NBA Stats totals and ESPN box scores](https://github.com/ismayc/nba-season-data/tree/b5b96b7dd49c9ffce1fee5ab23b7337de4ae612b/data/2025-26)

Download `per100.csv` and `box_scores.csv` from the pinned dataset into a directory, then run
`make seed-rotation ROTATION_SOURCES=/that/directory` to verify the order against them. Run
`backend/_build/default/seed/bin/nba_seed.exe rotation --source-dir /that/directory` with `SEED_DIR`
set to print the regenerated manifest for review. The command takes team membership from the
manifest, which follows the Character Guide.

## Historical statistics

Use regular-season **totals** for all appearances in 2021–22 through 2025–26.
`seasonYear` is the first year (2021–2025), and `minutes` is total minutes rounded to the
nearest whole minute. Use NBA's published season totals for full-season minutes and the pinned
Basketball-Reference `Player Totals.csv` for team splits or historical rows sourced there. Round
once per row. See the [Davis split exception](players/SOURCES.md#historical-minutes).
The opening rotation uses the separate pinned NBA totals described above.
The explicit column list determines the order of values in each insert. Each stats row requires
the fields below. See the [LeBron seed](players/lebron-james.sql) for a worked example.

| Columns | Source fields |
| --- | --- |
| `teamCode`, `seasonYear` | Team abbreviation or `TOT`, season start year |
| `games`, `starts`, `minutes` | GP, GS, MIN |
| `points`, `rebounds`, `offensiveRebounds`, `defensiveRebounds` | PTS, REB, OREB, DREB |
| `assists`, `steals`, `blocks`, `turnovers`, `fouls` | AST, STL, BLK, TOV, PF |
| `fieldGoalsMade`, `fieldGoalsAttempted`, `threesMade`, `threesAttempted` | FGM, FGA, 3PM, 3PA |
| `freeThrowsMade`, `freeThrowsAttempted` | FTM, FTA |

Optional `trueShootingPct`, `effectiveFieldGoalPct` and `usagePct` are fractions (37.6% is
`0.376`). TS is PTS divided by twice (FGA + 0.44 × FTA). Effective FG is
(FGM + 0.5 × 3PM) divided by FGA. Keep at least three decimals. Leave the percentage empty
when the denominator is zero or the source value is unverified. Optional `per`,
`winShares`, `boxPlusMinus` and `vorp` use the source's usual units.

Single-team seasons use one row. Each split covers at most 82 games. Traded totals can exceed
82. The checker flags averages above 48 minutes for overtime review and rejects totals
exceeding even [six overtimes per game](https://www.nba.com/news/history-this-date-in-nba-jan). Multi-team seasons have each team split and one `TOT`
with aggregate totals. Normalize real team aliases (`BRK` → `BKN`, `CHO` → `CHA`,
`PHO` → `PHX`) and aggregate markers (`2TM`, `3TM` → `TOT`). Use the real historical
team for each split, including seasons before a move to the guide team. The loader uses the
aggregate once for ratings. If the player logged zero appearances in the five-season window,
omit the stats and put a reason and supporting URL in `Player.noHistoryReason`.

### Opening salary tiers

Supply the reported 2025–26 base salary in whole USD, using a salary table like SalarySwish,
Spotrac, or HoopsHype. Count distinct documented base amounts on separate contracts once each.
A traded contract counts once. Equal-value deals count separately if signed separately. Use earned
two-way pay through the day before a conversion, then the new base from its effective date. For a
waiver or buyout, use season cash after give-backs and offsets. Exclude bonuses and cap-only
adjustments. Document exceptional totals in the [player source review](players/SOURCES.md). Use
`NULL` when there was no verified NBA salary. The loader computes the following cost.

| Real 2025–26 base salary | Opening cost |
| --- | ---: |
| `NULL` or $0 to $4,999,999 | 1 |
| $5,000,000 to $14,999,999 | 2 |
| $15,000,000 to $29,999,999 | 3 |
| $30,000,000 and above | 4 |

The opening season starts with a 45-unit cap and a 4-unit maximum, a 12–15 roster range and
50 popularity. Opening roster contracts start in 2026 at the computed cost. If a verified opening
payroll exceeds the cap, bring the totals to the dais. Record an approved opening cap change in
`00_league.sql` and rebuild before the full check. In play, the current charge comes from
`PlayerContract.salaryCost`, subject to the season's cap and individual maximum.

### Ratings

The executable formulas are in [`ratings.ml`](../../backend/seed/ratings.ml). Use 2021–22 through 2025–26
season weights **0.2, 0.4, 0.6, 0.8, 1.0**. Select one total per season, `TOT` if the
player played for multiple teams. Missing seasons contribute no counting totals. Let `W(field)`
be the sum of each season's total for that field multiplied by its weight. Use:

- `R(field, prior) = (36 × W(field) + 300 × prior) / (W(MIN) + 300)`
- `TS = (W(PTS) + 112) / (2 × (W(FGA) + 0.44 × W(FTA) + 100))`
- `3P = (W(3PM) + 35) / (W(3PA) + 100)`
- `FT = (W(FTM) + 37.5) / (W(FTA) + 50)`
- `A` = the weighted mean of `min(GP / 82, 1)` through 2025–26. Start with the
  earlier of the first observed season and the player's draft year, clamped to 2021–22.
  With no known draft year, start at the first observed season. Seasons with no appearances
  in this span contribute zero availability at their full weight.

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

The loader sets `basis = 'NBA_STATS'` when historical stats exist. The defense dimension is a box-score
proxy. For a player with no NBA history, set `basis = 'PROJECTION'` and start with these
primary-position values. Durability is 70. Use the same overall formula.

| Position | Offense | Defense | Shooting | Playmaking | Rebounding |
| --- | ---: | ---: | ---: | ---: | ---: |
| PG | 58 | 54 | 61 | 66 | 43 |
| SG | 59 | 55 | 63 | 55 | 46 |
| SF | 58 | 58 | 58 | 54 | 52 |
| PF | 56 | 61 | 53 | 49 | 61 |
| C | 55 | 64 | 44 | 47 | 66 |

Add `max(0, 15 − floor((rank − 1) / 4))` to the five skill dimensions before
clamping. Use the sourced prospect scouting rank if present, otherwise the real overall
draft pick number. Undrafted players without a prospect rank get the position baseline.

## Draft-pick files

Use `DraftPick` with required columns `draftYear`, `round`, `originalTeam`, `ownerTeam`,
`originalPickNumber` and `status`, plus optional `protectionNotes`. Use the original
team's uppercase abbreviation in the filename and `originalTeam`. For example, the LAL
2029 first owed to Dallas lives in `LAL.sql` with `originalTeam = 'LAL'` and
`ownerTeam = 'DAL'`. Each legacy file covers both rounds of 2026 through 2031.
Use the published overall 2026 pick numbers 1–30 for round 1 and 31–60 for round 2;
`originalPickNumber` is empty for every other year. The actual committee order uses
`pickNumber`, which the dais fills during play.

[SEA](draft-picks/SEA.sql) and [LVJ](draft-picks/LVJ.sql) each own 12 picks across the same
years and their published numbers are empty. The dais slots their 2026 picks into the committee
order after the expansion draft.

Use `AVAILABLE` for a known owner. For claims such as outstanding protections, swaps or
pools, use `UNRESOLVED` and transcribe the terms into `protectionNotes`; use a
provisional owner if known. Refer to related picks by original team, year and round. Use
`FORFEITED` for an extinguished pick.

## Prospect and free-agent files

A prospect file has `DraftProspect ("draftYear", "scoutingRank", "scoutingNotes")`.
`scoutingNotes` is optional. Use a real class (2026, 2027 or 2028) and a unique positive
overall rank within that class. Cite the ranking source, and use a consistent class board
when combining sources. Leave `Player.draftPickNumber` empty for prospects entering the
committee draft. Omitted bio draft years default to the class year. Known birth dates must
allow the prospect to turn 19 by year-end. Use a sourced `Player.noHistoryReason` when applicable.

A free-agent file has just the bio and any NBA history. Use a real player eligible for the
opening pool and cite the basis for eligibility. The loader creates an available 2026 listing.
Both pools start unrostered and without contracts. The office records any team eligibility
restrictions and bids during play.

## Reference sources

For opening height and weight, the index replaces rolling NBA game notes with the
2025–26 roster tables. The [Bulls roster](https://www.basketball-reference.com/teams/CHI/2026.html)
lists Josh Giddey at 6 ft 7 in and 214 lb. The [Wizards roster](https://www.basketball-reference.com/teams/WAS/2026.html)
lists Will Riley at 6 ft 9 in and 180 lb and Tristan Vukčević at 7 ft and 220 lb.

LeBron's profile, totals, advanced stats, and base salary are sourced below. His opening
Lakers assignment follows the Character Guide. [NBA player profile](https://www.nba.com/stats/player/2544),
[LakerStats regular-season totals](https://www.lakerstats.com/player-stats-bio/?pname=lebron_james),
[Basketball-Reference advanced stats](https://www.basketball-reference.com/players/j/jamesle01.html),
[official 2025–26 season review](https://cdn.nba.com/manage/2026/10/2026-27-NBA-Guide_v2.pdf#page=14),
[SalarySwish contract](https://www.salaryswish.com/players/lebron-james).

The Lakers asset file follows Rob Pelinka's table in the Character Guide. The league's
published order identifies Golden State as the owner of the Lakers' original 2026 second.
[NBA Communications draft order](https://pr.nba.com/2026-nba-draft-lottery-results/).
