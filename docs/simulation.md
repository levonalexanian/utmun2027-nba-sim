# Simulation engine

League Office commands use the `nba_sim.engine` Dune library. `Engine` exposes the
deterministic model through `Game`, `Standings`, `Postseason`, `Lottery`, and `Rng`.
`Engine.Db` applies it to the league through Caqti and SQLite.

## Schedule and replay

A newly generated schedule has 1,312 games on 164 calendar days, with eight games per day and
at most one game per team per day. Each team plays 41 home and 41 away games.
Teams meet twice across conferences, four times within divisions, and three or
four times elsewhere in their conference. Day 1 is October 20 of the season's
start year. The engine persistence interface accepts date-based commands such as
`Through_date`. The HTTP controls use the League Office simulation modes.
Rescheduling can leave idle or partially filled days and extend the calendar.
Use the stored game days and the simulation preview for progress estimates.
The committee trade deadline coincides with the last regular-season day.
[HTTP simulation controls](api.md#dashboard-simulation-and-phases)

The Background Guide calls this an 82-day season. The simulator counts 82 games
per team across 164 calendar days so teams have rest days. Day 82 is halfway.
Use day 164 for the deadline unless a game has moved to a later day.
New schedules give each team 20 or 21 home games per half and split four-game
matchups evenly between venues. Existing schedules keep their original venues.

Each game uses the SplitMix64 v1 stream initialized from its stored `Game.seed`.
The schema protocol specifies the SHA-256 keys for game and lottery seeds. The
schedule shuffles rounds and venues using a separate `nba-mun/v1|schedule|year|seasonSeed`
stream. Rescheduled rows keep their game seeds. Replay also needs the original
lineups, ratings, tactics, injuries and recent workload. The pre-run snapshot
preserves these inputs as well as the prior results. The RNG algorithm and seed
derivation stay fixed at v1. Model changes can draw a different number of values
per event and produce different results with the same seed. Replay requires
the original engine version and the full league roster used to calibrate skill.
[Seed protocol](../prisma/README.md#deterministic-randomness)

## Game model

Possessions run with five active players per team. Made shots and free throws
set the score and drive plus/minus for all ten players on the court. Misses,
turnovers and fouls produce the rest of the box score. Regulation has 240
player-minutes per team. A tie adds five-minute overtime periods until one team
wins, with 25 more player-minutes per side each time. Offenses alternate after
each completed possession. The team with the final possession can choose a shot
to tie or take the lead when trailing by up to three. A missed two-point shot
with a shooting foul awards two free throws. A missed three-pointer with a
shooting foul awards three. Tipoff requires five healthy players per team.
A player leaves at six fouls. If the rotation runs
out, the game uses healthy non-rested reserves first, then healthy rested players.
If the healthy eligible bench is exhausted, a healthy fouled-out player can
fill the emergency lineup. The box score includes a DNP reason for every inactive roster spot.

Before a run, the engine calculates the mean and standard deviation of each
skill dimension from every rostered player's rating, including inactive and
injured players. It clamps calibration ratings to 1–99, divides the difference
from the mean by the larger of 5 and the population standard deviation, then
clips the result to [−4, 4]. It uses those scores for shot quality, usage, turnovers,
blocks, and rebounding. Durability stays on its original scale. The league
reference stays fixed across the run and updates after roster or rating changes.

| Knob | Effect |
| --- | --- |
| Player ratings and position | Offense and playmaking shape shot volume. Shooter skill and on-court team offense and defense shape efficiency. Position and team tactics set three-point frequency. Defensive and rebounding ratings influence coverage, steals, blocks and who collects misses. |
| Rotation and target minutes | Healthy starters open the game in rotation order, with reserves filling any empty slots. Feasible positive targets take priority. Blank targets share the remaining minutes by rotation weight. The engine redistributes infeasible minutes and reserves up to four closing minutes for the five highest-minute eligible players. A zero target keeps a player out of the initial rotation when five others are available. Healthy players with a zero target can still enter after fouls. The default rotation tightens from ten to eight players in the postseason. |
| Pace, three-point emphasis and defensive focus | Pace sets possession volume by up to two possessions from the baseline. Each step in three-point emphasis shifts shot selection by 2.5 percentage points. Perimeter or interior focus changes the corresponding shot's make chance by roughly one percentage point. |
| Staff and development | Head coaches adjust shot efficiency by up to 0.09 percentage points per quality point of advantage. Development adds 0.04 to 0.12 standard deviations as quality rises from 0 to 10. A targeted plan applies the bonus to one skill. Balanced training divides it evenly across shooting, playmaking, defense and rebounding. Nutrition and load management can reduce injury risk by up to 25% combined. |
| Home court, fatigue and morale | Home court modestly improves scoring chances. Minutes in the previous two calendar days and heavy minutes during a game reduce efficiency. Owning at least one used pick flagged for morale that season gives the team a shooting bonus that fades over the first 20 regular-season days. The team receives one bonus regardless of the number of flagged picks. |
| Injuries | Healthy players can sustain injuries after an appearance. Minutes, recent workload and durability affect risk. Most absences last one to three games, with rarer absences of up to 45 games. The engine caps new injuries so each team keeps at least five healthy players. If more players roll an injury than the floor allows, the seeded stream selects among them. Injury counts apply to the season in which they occur and follow the player through trades in that season. When injuries overlap, the longest remaining absence supplies the DNP reason and all active injuries for that season count down together. |

## Standings, playoffs and lottery

Regular-season ranks use win percentage, then winning percentage in games within
the tied group, conference win percentage, average point differential and team
abbreviation. A record with zero games counts as .500 for comparisons. Conference
standings seed the play-in and playoffs. Finals home court uses the league-wide
regular-season ranking.

Seeds 7 and 8 play for the seventh seed. The loser hosts the winner of 9 versus
10 for the eighth seed. The bracket follows the schema's fixed series slots.
Series end at four wins, with the higher seed hosting games 1, 2, 5 and 7 as
needed. The engine schedules the next round once every series in the preceding
round has a winner. The public bracket shows the next round only after
the Office reveals every series in the preceding round.

For later drafts, the committee draws four of the 16 non-playoff franchises
without replacement. Non-play-in teams get three tickets, with the three
worst-ranked teams receiving two. Eliminated 9/10 seeds receive two, and
eliminated 7/8 seeds receive one. The remaining slots follow the reverse
regular-season ranking. The 2026 order follows the published draft with the
League Office's assignments for Seattle and Las Vegas. After expansion, the
dais compares roster strength and generally gives the weaker team earlier
picks, preserving the relative order of existing teams. Lottery slots belong to
the original franchises. The office applies the result to draft assets, using
their recorded ownership and adjudicated protections. [NBA lottery weights](https://www.nba.com/news/nba-board-governors-approve-new-draft-lottery-system)

`Lottery.lottery` takes all 32 original franchises in reverse league-wide
regular-season order, including tiebreakers, as `~worst_first`. In 2027 the
Washington original first becomes eligible at pick 2 and Utah's at pick 6,
even after a trade. Both have zero first-draw weight.

## Persistence and recovery

The phase preparation commands use savepoints and can run inside the office's
phase transaction. Enable SQLite foreign keys when opening the connection,
before starting any transaction. The engine reports unrecoverable savepoint errors as
`Db.Transaction_cleanup_failed`, with the original error and recovery outcome.
The connection owner must discard the connection if full rollback cannot be
confirmed.

For a simulation, the office holds its write lock, creates a durable pre-run
snapshot, and passes its key to `Engine.Db.run`. For each distinct run, use
`Engine.Checkpoint_key.generate ()` and serialize with
`Engine.Checkpoint_key.to_string`. New keys must be basenames with exactly
32 lowercase hexadecimal digits followed by `.db`. The run writes
results, injuries, completion details and one private `SIM_RUN` entry together.
In the engine persistence interface, a retry returns the recorded result when
the snapshot key identifies an active `SIM_RUN` for the same season and command.
A key still linked to a rolled-back run or a different action returns a conflict.
Pruning and restores can clear `LeagueTransaction.snapshotFile`. After that,
a retry can execute again. Check the audit log before retrying. Audits
written before completion details were introduced replay with no completion
summary. New audits keep the before and after checkpoints alongside the range
of dates on which the run played games.

Cancellation commits completed day batches and records the action, even when
it occurs before the first game. A regular-season command can advance across
an idle day and records the cursor advance. A command with no remaining dates
or eligible postseason games returns a conflict before checking cancellation.
Pending regular-season games must stay ahead of the cursor. Repair the listed
dates if an engine conflict reports stranded games.

`Db.standings` ranks revealed regular-season finals. `Db.seeds`, `Db.bracket`,
`Db.bracket_series`, `Db.run_lottery`, `Db.run_lottery_plan` and the simulation
completion summary carry office-only data, including unrevealed winners and slots.
Public and projector responses must use
`revealedAt` for game scores, boxes and series winners and gate downstream
matchups and seeds on the results that produce them. Lottery reveals release
slots from 16 down to 1 according to `lotteryRevealedCount`. Revealing the Finals
allows the office to call `POST /api/admin/phase/advance` with
`expectedPhase: "PLAYOFFS"` and `confirmation: "ADVANCE"`. That command changes
the season to `COMPLETE`. [Snapshot and rollback protocol](../prisma/README.md#snapshots-and-rollback)

## Calibration checks

The real-roster calibration smoke test migrates a scratch database and loads
the checked-in SQL seeds with the standard Node loader. It protects the first
eight rotation slots on each legacy team, takes at most one reserve from each
team, and alternates 24 selections between Seattle and Las Vegas. It checks
broad bounds for scoring, shooting, win spread, overtime, stat leaders and
foul-outs across 1,312 regular-season games. Committee rosters are set by the
office's actual expansion draft.

| Metric | Aggregation |
| --- | --- |
| Individual team score band | Share of final scores from 95 to 140 points inclusive, counting both teams in each game. |
| Home win share | Home wins divided by all regular-season games. |
| Roster strength and wins | Win rate of the highest strength quartile minus the lowest. Sort the teams by mean rostered overall rating, breaking ties by team ID, and count each team's regular-season games in its quartile. |
| Pinned score distribution | The 10th, 50th and 90th percentiles of all team scores from three fixed schedule seeds using the synthetic unit-test roster. |
