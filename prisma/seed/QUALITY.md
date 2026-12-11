# League seed data quality

Audit completed December 11, 2026 from a freshly migrated and seeded SQLite database. The full check passed for 450 opening players, 384 picks across 32 teams, 64 prospects in each of the three classes, and 41 free agents. Each established team opens with 15 players. Player identities, roster assignments, pick coverage, and pool membership passed the existing checks.

## Source audit

The sample was drawn from input revision `a23dc9b5fd02596c89cfcaf8e0d66916f471dd4a`.
The [sample list](audit-sample.tsv) records all 60 selected players.

- **Opening players and free agents.** Audited 40 opening players and 10 free agents for identity, bio and regular-season history, covering 248 seeded stat rows from 2021–22 to 2025–26. The draw used Python `random.Random(20261211)` with sorted filenames and sampled the opening, prospect and free-agent directories in that order. [NBA player profiles](https://www.nba.com/players) · [2025–26 NBA roster archive](https://github.com/sportsdataverse/sportsdataverse-data/releases/tag/nba_stats_rosters) · [Basketball-Reference totals and advanced exports](https://github.com/sumitrodatta/bball-reference-datasets/tree/2193619c0ebb671b8a3ce495edfbeaa666726e5c/Data)
- **League-wide follow-up.** After finding differences between published totals, compared all 2,084 team-season rows with NBA regular-season box scores, including games and starts. Checked 1,870 season totals against the NBA season feed and 598 rows against the 2025–26 NBA season review. Corrected 19 team-season rows and Trendon Watford’s 2025–26 listed weight. Used the official box scores to resolve counting-stat differences and the season review to corroborate 2025–26 corrections. [NBA box-score archive](https://github.com/sportsdataverse/sportsdataverse-data/releases/tag/nba_stats_player_boxscores) · [NBA season totals archive](https://github.com/sportsdataverse/sportsdataverse-data/releases/tag/nba_stats_player_season_stats) · [NBA season review](https://cdn.nba.com/manage/2026/10/2026-27-NBA-Guide_v2.pdf#page=10) · [Watford’s Philadelphia profile](https://www.nba.com/stats/player/1630570/)
- **Prospects.** Audited 10 prospects across all three classes for bio and available pre-draft stats. The sample covered four 2026, five 2027 and one 2028 prospect. Added Cayden Daughtry’s verified U17 tournament line. [NBA 2026 draft profiles](https://www.nba.com/draft/2026/prospects) · [Cheickh Niang’s Basketball-Reference international stats](https://www.basketball-reference.com/international/players/cheichk-niang-1.html) · [Daughtry’s FIBA profile](https://www.fiba.basketball/en/players/386978-cayden-daughtry)

## Ratings and payroll

Nikola Jokić (90), Luka Dončić (85), Shai Gilgeous-Alexander (84) and Victor Wembanyama (84) lead the opening ratings. The 449 opening players with NBA history range from 57 to 90. The 192 prospect projections range from 56 to 72. Average opening ratings increase with each salary tier.

| Salary cost | Opening players | Average overall |
| ---: | ---: | ---: |
| 1 | 196 | 65.8 |
| 2 | 135 | 68.4 |
| 3 | 59 | 69.9 |
| 4 | 60 | 75.3 |

| Payroll | Teams |
| ---: | --- |
| 34 | ORL |
| 33 | CHI, LAC, LAL |
| 32 | ATL, MIN |
| 31 | CLE, DET, NYK, OKC, POR |
| 30 | DAL, HOU, NOP |
| 29 | IND, PHI, PHX, SAS, TOR |
| 28 | CHA, DEN, GSW, SAC |
| 27 | BOS, MEM, MIA |
| 26 | BKN, UTA, WAS |
| 25 | MIL |
| 0 | LVJ, SEA |

No team exceeds the 45-unit cap. Established teams average 29.4 units and have 11–20 units of room before expansion. Keep the [documented tiers](README.md#opening-salary-tiers) and the 45-unit starting cap. If the dais wants tighter budgets, a 40-unit cap would give every established team 6–15 units of initial room. Orlando would still have room for one 4-unit and one 2-unit contract, subject to roster space.

## Caveats

- Assignments and free-agent availability follow the committee’s opening scenario. Subsequent real NBA assignments and contracts can differ. The 2026 board uses pre-draft rankings and later classes use scouting projections. College and international figures appear in scouting notes. [NBA free-agent tracker](https://www.nba.com/players/free-agent-tracker/2026) · [2026 consensus board](https://www.rookiescale.com/2026-consensus-board/)
- Listed measurements can change between seasons. Some counting totals differ by one or two between stat feeds, and providers round minutes and update advanced metrics independently. The audit prioritizes regular-season box scores and contemporaneous bios for opening players.
- Contract sources handle waived deals and partial-season pay differently. The tier calculation uses the documented base-salary rule. The ratings lean on per-minute production and box-score defense, which can rate efficient reserves near established starters.
