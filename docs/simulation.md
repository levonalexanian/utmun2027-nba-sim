# Simulation engine

League Office commands use the `nba_sim.engine` Dune library. `Engine` exposes the
deterministic model and `Engine.Db` applies it to the league through Caqti and SQLite.

## Schedule and replay

The schedule has 1,312 games on 164 calendar days, with eight games per day and
at most one game per team per day. Each team plays 41 home and 41 away games.
Teams meet twice across conferences, four times within divisions, and three or
four times elsewhere in their conference. Day 1 is October 20 of the season's
start year, including for date-based sim commands. The committee trade deadline
coincides with the last regular-season day.

Each game uses the SplitMix64 v1 stream initialized from its stored `Game.seed`.
The schema protocol specifies the SHA-256 keys for game and lottery seeds. The
schedule shuffles rounds and venues using a separate `nba-mun/v1|schedule|year|seasonSeed`
stream. Rescheduled rows keep their game seeds. Replay also needs the original
lineups, ratings, tactics, injuries and recent workload. The pre-run snapshot
preserves these inputs as well as the prior results. [Seed protocol](../prisma/README.md#deterministic-randomness)

## Game model

Possessions run with five active players per team. Made shots and free throws
set the score and drive plus/minus for all ten players on the court. Misses,
turnovers and fouls produce the rest of the box score. Regulation has 240
player-minutes per team. A tie adds five-minute overtime periods until one team
wins, with 25 more player-minutes per side each time. The box score includes a
DNP reason for every inactive roster spot.

| Knob | Effect |
| --- | --- |
| Player ratings and position | Offense and playmaking determine shot volume. Offense and shooting determine efficiency, with position shaping shot selection. Defensive and rebounding ratings influence coverage, steals, blocks and who collects misses. |
| Rotation and target minutes | Healthy starters and rotation order determine playing time. Explicit positive targets are scaled to the available minutes. Zero targets rest players when five others can take the floor. The default rotation tightens from ten to eight players in the postseason. |
| Pace, three-point emphasis and defensive focus | Pace sets possession volume by up to two possessions from the baseline. Each step in three-point emphasis shifts shot selection by 2.5 percentage points. Perimeter or interior focus changes the corresponding shot's make chance by roughly one percentage point. |
| Staff and development | Head coaches adjust shot efficiency by up to 0.15 percentage points per quality point of advantage. The selected development plan gives a small bonus to the relevant rating. Nutrition and load management can reduce injury risk by up to 25% combined. |
| Home court, fatigue and morale | Home court modestly improves scoring chances. Minutes in the previous two calendar days and heavy minutes during a game reduce efficiency. Draft morale provides a small shot bonus that fades over the first 20 regular-season days. |
| Injuries | Healthy players can sustain injuries after an appearance. Minutes, recent workload and durability affect risk. Most absences last one to three games, with rarer absences of up to 45 games. An injured player serves missed games with their current team, including after a trade. |

## Standings, playoffs and lottery

Regular-season ranks use win percentage, then winning percentage in games within
the tied group, conference win percentage, average point differential and team
abbreviation. A record with zero games counts as .500 for comparisons. Conference
standings seed the play-in and playoffs. Finals home court uses the league-wide
regular-season ranking.

Seeds 7 and 8 play for the seventh seed. The loser hosts the winner of 9 versus
10 for the eighth seed. The bracket follows the schema's fixed series slots.
Series end at four wins, with the higher seed hosting games 1, 2, 5 and 7 as
needed. Rounds open when every series of the preceding round is complete.

For later drafts, the committee draws four of the 16 non-playoff franchises
without replacement. Non-play-in teams get three tickets, with the three
worst-ranked teams receiving two. Eliminated 9/10 seeds receive two, and
eliminated 7/8 seeds receive one. The remaining slots follow the reverse
regular-season ranking. The 2026 order follows the published draft with the
League Office's assignments for Seattle and Las Vegas. [NBA lottery weights](https://www.nba.com/news/nba-board-governors-approve-new-draft-lottery-system)

## Persistence and recovery

The office calls each `prepare_*` helper inside its phase-change transaction.
For a simulation command, it holds the office write lock and creates a durable
pre-run snapshot before calling `Engine.Db.run` with the snapshot key. The run
advances completed days and commits results, injuries, and one private
`SIM_RUN` entry together. A retry with the same snapshot key and command
returns the recorded result. Cancellation is checked between days and commits
any days already completed. The office phase actions explicitly start the
regular season, play-in and playoffs. Postseason games, series winners and
dependent public details follow the office reveal workflow. [Snapshot and rollback protocol](../prisma/README.md#snapshots-and-rollback)
