# NBA simulation HTTP API

Call the API on the site's origin under `/api`. JSON keys use camel case. Team identifiers in URLs, filters, and writes are uppercase abbreviations such as `LAL` and `LVJ`. Player URLs and expansion selections use slugs such as `lebron-james`. An NBA draft selection uses the prospect ID. Other entity identifiers are positive integers. `season` in a query string is the season's starting year, such as `2026` for 2026–27. Omit it to use the current season. Timestamps are UTC ISO 8601 strings. `Bio.birthDate` uses the date-only format `YYYY-MM-DD`. Missing scalar data is `null` and empty collections are `[]`.

## Auth, errors, and polling

Send `Authorization: Bearer <ADMIN_TOKEN>` on every `/api/admin/*` request. The server reads `admin-token` from systemd’s `CREDENTIALS_DIRECTORY` when the file exists. Otherwise it reads `ADMIN_TOKEN`. With `APP_ENV=production`, a configured systemd credentials directory, or a non-loopback listener, startup requires at least 32 URL-safe ASCII characters (`A-Z`, `a-z`, `0-9`, `._~-`). Use a randomly generated token in production. The development token defaults to `dev` on loopback. Both token sources trim surrounding whitespace. Send `Content-Type: application/json` on writes and pass `{}` for an empty JSON body. All admin JSON responses and downloads use `Cache-Control: private, no-store`. Public GETs need no token and serve the same public representation to everyone. The health probe and API error responses are uncached.

Successful reads return 200. Admin writes return 200 unless listed otherwise. The origin returns errors in this envelope. Use the message in an inline form error and preserve the entered values.

```json
{"error":{"code":"CAP_EXCEEDED","message":"LAL would exceed its salary cap by 2.","details":{"team":"LAL","overBy":2}}}
```

| HTTP | Codes and meaning |
| --- | --- |
| 400 | `INVALID_REQUEST` for invalid JSON, fields, query parameters, or typed confirmation |
| 401 | `UNAUTHORIZED` for missing or invalid admin credentials |
| 404 | `NOT_FOUND` for an unknown URL resource or an unavailable recovery point |
| 405 | `METHOD_NOT_ALLOWED` with `Allow` for a known route |
| 409 | `CONFLICT`, `INVALID_PHASE`, `TRADE_INVALID`, `CAP_EXCEEDED`, or `SIMULATION_BUSY` and the conflicts below when state prevents an action or preview |
| 413 | `PAYLOAD_TOO_LARGE` for JSON over 64 KiB |
| 415 | `UNSUPPORTED_MEDIA_TYPE` when a JSON write does not have `Content-Type: application/json` |
| 429 | Origin `RATE_LIMITED` with `Retry-After` in seconds |
| 500 | `INTERNAL_ERROR` for an unexpected failure |
| 503 | `UNAVAILABLE` when seeded league state or a simulation service is unavailable |

Other 409 codes suggest specific next steps.

| Code | Action |
| --- | --- |
| `BID_LIMIT`, `BID_UNAVAILABLE` | Review attempts, availability and eligibility. |
| `DRAFT_HISTORY_INVALID`, `TRADE_DEPENDENCY` | Check the audit trail for dependent changes before reversing a decision. |
| `EXPANSION_INFEASIBLE`, `LINEUP_UNAVAILABLE` | Review available players and roster constraints. |
| `ROSTER_CHANGED`, `ROTATION_LIMIT`, `ROTATION_SLOT_OCCUPIED` | Reload the team and adjust the rotation. |
| `SIMULATION_PLAN_STALE` | Preview again and confirm the new plan. |
| `STALE_DRAFT`, `STALE_SETTINGS`, `TRADE_CHANGED` | Reload the affected view and confirm the new values. |
| `STALE_UNDO`, `ROLLBACK_IMPACT_CHANGED` | Return to the audit log and review the available Undo target or rollback impact. |
| `SNAPSHOT_INVALID` | Choose a different validated recovery point. |

`details` is an object or `null`. Input errors identify the field in `details.field` when one field is responsible. Nested type errors use paths such as `assets[0].playerSlug`. Unknown player slugs and pick IDs return 400 with indexed field paths. Show a form-level error when the field does not identify a row. A known ineligible asset produces an `ASSET_UNAVAILABLE` entry in `issues`. Trade preview returns a validation result for well-formed requests that fail league rules.

The server trims text and checks UTF-8 byte lengths. Supplied notes and reasons must be nonblank, contain no NUL, and fit in 1,000 bytes. The limits for `actorNote`, staff `name`, and player search `q` are 300, 100, and 80 bytes respectively.

Public data GETs include an `ETag` and `Cache-Control: public, max-age=0, s-maxage=5, must-revalidate`. Revalidate with `If-None-Match`, and reuse the prior body on an empty 304. The origin caches successful reads for 30 seconds and invalidates them after committed public changes. Private bids, pending trade submissions and rejections leave public data unchanged. The [shared edge](infra.md#traffic-and-cpu) caches anonymous, query-free teams, status, standings and popularity reads plus the exact homepage schedule, transaction and leader queries. Other reads still benefit from origin caching and browser revalidation. Poll the projector's visible view and status every five seconds, with staggered requests. Public pages can poll the status strip every 15 seconds and refresh visible data at the same interval while a session is active. Pause polling in background tabs. Public reads share an origin limit of 1,200 per 10 seconds per IP. New cache fills have a separate limit of 600 per 10 seconds per IP, with up to 32 concurrent fills per IP and 128 across the origin. The origin allows 256 concurrent waiters for a single fill and 2,048 across fills. Stagger retries on shared Wi-Fi.

The origin allows 10 failed admin authentications, 240 authorized admin GETs, and 90 authorized admin writes per 10 seconds per IP. Only one database dump can run at a time across the origin, with at least 30 seconds between dump starts. Cloudflare limits `/api/admin/*` to 300 requests per 10 seconds per IP per edge location. Handle edge errors that omit the JSON envelope or `Retry-After`, and honor the header when present.

## Public reads

Types in the tables refer to the shapes below. `season` accepts 2026–9999, and `day` accepts 1–10,000. List endpoints with `limit` and `offset` accept a limit of 1–100 (default 50) and a nonnegative safe integer offset (default 0). Continue using the returned `nextOffset` until it is `null`.

| GET | Query parameters | Response |
| --- | --- | --- |
| `/api/health` | | `{"status":"ok"}` |
| `/api/status` | | `Status` |
| `/api/standings` | `season?` | `{seasonYear, conferences: {conference, teams: Standing[]}[], divisions: {conference, division, teams: Standing[]}[]}` |
| `/api/schedule` | `season?, day?, team?, stage?, limit?, offset?` | `{seasonYear, day: number \| null, games: Game[], nextOffset}` |
| `/api/games/:id` | | `{game: Game, home: Box, away: Box, injuries: Injury[]}` |
| `/api/teams` | | `{teams: (Team & {wins: number})[]}` |
| `/api/teams/:team` | | `{team: Team, standing: Standing, cap: Cap, roster: RosterPlayer[], picks: Pick[], unassignedPicks: Pick[], tactics: Tactics \| null, staff: Staff[], recentGames: Game[], transactions: Transaction[]}` |
| `/api/players` | `q?, team?, position?, pool?, limit?, offset?` | `{players: PlayerCard[], nextOffset}` |
| `/api/players/:slug` | `season?` for the game log and current-season row | `{player: PlayerCard, bio: Bio, ratings: Ratings \| null, contract: Contract \| null, historicalStats: HistoricalStats[], currentSeasonStats: SeasonStats \| null, seasonStats: SeasonStats[], gameLog: {game: Game, team: string, line: Line}[]}` |
| `/api/leaders` | `season?, stat?, limit?` | `{seasonYear, stat, minGames, leaders: {rank, player: PlayerCard, games, value: number}[]}` |
| `/api/playoffs` | `season?` | `{seasonYear, playIn: Game[], series: Series[]}` |
| `/api/draft` | `season?` | `Draft` |
| `/api/free-agents` | `season?` | `{seasonYear, maxIndividualSalary, freeAgents: FreeAgent[]}` |
| `/api/transactions` | `season?, team?, kind?, limit?, offset?` | `{seasonYear, transactions: Transaction[], nextOffset}` |
| `/api/popularity` | `season?, limit?, offset?` | `{value, history: PopularityChange[], nextOffset}` |

- Schedule stages are `REGULAR_SEASON`, `PLAY_IN`, and `PLAYOFFS`. Game day numbers are positive and continue across stages within the same season. With neither a day nor a team, the response uses the most recent publicly revealed game day (or the first scheduled day). With only a team, the response lists that team's games in chronological order. A team page includes up to five recent finals and ten transactions for that team.
- On a roster, `salaryCost` is the active charge or 0 for an inactive contract. Unrostered cards use `openingSalaryCost`. `activeSalaryCost` is null without an effective contract. Committee draft results supply the bio year and pick when selected. After a draft closes, unsigned players from that class can be listed by the Office.
- Player positions are `PG`, `SG`, `SF`, `PF`, and `C`. The position filter matches primary and secondary positions. `pool` accepts `ROSTER`, `FREE_AGENT`, or `PROSPECT`. `q` matches a name or slug. Player logs return up to 25 games, newest first.
- Leader stats are `PTS`, `REB`, `AST`, `STL`, `BLK`, `TOV`, `MIN`, `FG_PCT`, `THREE_PCT`, and `FT_PCT`. The default is `PTS`. Counting stats are per game, percentages are fractions, and only revealed regular-season appearances count. Qualification requires at least one game and at least 50% of the average number of revealed games per team, rounded up. Percentages require at least one attempt. The leaders limit defaults to 20.
- Popularity history pages start with the most recent changes and return each page in ascending ID order. `value` reports the current meter or the value at the end of a completed season, including a season with zero changes.
- In historical free-agent listings, `status`, `signedTeam`, and `salaryCost` describe the requested season. The nested `player` card reflects the live league roster and free-agent pool.
- The draft board also accepts `year` as a legacy alias for `season`. Supply one query parameter.
- Regular-season finals and box scores become public at commit. Play-in and playoff finals stay hidden until the Office reveals them. A hidden final has the same public shape as a scheduled game. Playoff dates and matchups appear after all series in the prior round are public. Game IDs can have gaps. Team plus/minus is the scoring margin. The game log identifies the team represented at game time. Lottery slots appear from the highest number down to one as the office reveals them. Public draft and team pages mask `pickNumber` for unrevealed current first-round lottery slots. `originalPickNumber` remains the historical published position. Free-agent bid amounts and identities are visible only in the office until a signing.
- Standings rank by win percentage and use the engine's head-to-head, conference record, point differential, and abbreviation tiebreakers. `seed` is always the conference rank, including in the division view. `gamesBack` is relative to the top of the displayed group.

### Shared types

```ts
type Phase = "EXPANSION_DRAFT" | "DRAFT_LOTTERY" | "DRAFT" | "FREE_AGENCY"
  | "OFFSEASON" | "REGULAR_SEASON" | "PLAY_IN" | "PLAYOFFS" | "COMPLETE";
type Status = {
  seasonYear: number; phase: Phase; simDay: number; popularity: number;
  tradeDeadlinePassed: boolean;
};
type Team = {
  id: number; abbreviation: string; name: string; conference: "EAST" | "WEST";
  division: string; gmName: string; isExpansion: boolean;
};
type Standing = {
  team: string; seed: number; playoffSeed: number | null; wins: number;
  losses: number; winPct: number | null; gamesBack: number;
  homeWins: number; homeLosses: number; awayWins: number; awayLosses: number;
  lastTenWins: number; lastTenLosses: number; streak: string | null;
};
type Game = {
  id: number; seasonYear: number; stage: string; day: number;
  homeTeam: string; awayTeam: string; status: "SCHEDULED" | "FINAL";
  homeScore: number | null; awayScore: number | null; overtimePeriods: number;
  revealed: boolean; playInSlot: string | null; seriesId: number | null;
  seriesGameNumber: number | null;
};
type Totals = {
  minutes: number; points: number; rebounds: number; offensiveRebounds: number;
  defensiveRebounds: number; assists: number; steals: number; blocks: number;
  turnovers: number; fouls: number; fieldGoalsMade: number; fieldGoalsAttempted: number;
  threesMade: number; threesAttempted: number; freeThrowsMade: number;
  freeThrowsAttempted: number;
};
type Line = Totals & {
  playerSlug: string; playerName: string; isStarter: boolean;
  plusMinus: number; dnpReason: string | null;
};
type Box = {team: string; lines: Line[]; totals: (Totals & {plusMinus: number}) | null};
type Injury = {playerSlug: string; playerName: string; description: string; gamesOut: number};
type PlayerCard = {
  id: number; slug: string; name: string; position: string;
  secondaryPosition: string | null; team: string | null; jerseyNumber: string | null;
  openingSalaryCost: number; activeSalaryCost: number | null;
  salaryCost: number; injured: boolean; freeAgent: boolean; prospect: boolean;
  birthDate?: string | null; heightInches?: number | null; weightLbs?: number | null; draftYear?: number | null;
};
type RosterPlayer = PlayerCard & {rotationOrder: number | null; isStarter: boolean;
  targetMinutes: number | null; overall: number | null};
type Bio = {
  birthDate: string | null; heightInches: number | null; weightLbs: number | null;
  country: string | null; college: string | null; previousTeam: string | null;
  draftYear: number | null; draftPickNumber: number | null; draftClassYear: number | null; yearsPro: number;
  salary2025Usd: number | null; noHistoryReason: string | null;
};
type Ratings = {
  basis: "NBA_STATS" | "PROJECTION"; overall: number; offense: number; defense: number;
  shooting: number; playmaking: number; rebounding: number; durability: number;
};
type Contract = {status: "ACTIVE" | "EXPIRING"; salaryCost: number; startSeasonYear: number; endSeasonYear: number | null};
type SeasonStats = Totals & {seasonYear: number; games: number; starts: number};
type HistoricalStats = SeasonStats & {teamCode: string; trueShootingPct: number | null;
  effectiveFieldGoalPct: number | null; usagePct: number | null; per: number | null;
  winShares: number | null; boxPlusMinus: number | null; vorp: number | null};
type Cap = {maxIndividualSalary: number; maxStarters: number; regulationMinutes: number; used: number; limit: number; room: number; rosterCount: number; rosterMin: number; rosterMax: number};
type Tactics = {pace: number; threePointEmphasis: number; defensiveFocus: string; loadManagement: number;
  developmentPlan: string; notes: string | null};
type Staff = {role: string; name: string | null; quality: number; plan: string | null};
type Series = {id: number; slot: string; round: string; conference: string | null;
  higherSeedTeam: string; lowerSeedTeam: string; higherSeed: number | null; lowerSeed: number | null;
  higherSeedWins: number; lowerSeedWins: number; winnerTeam: string | null;
  revealed: boolean; games: Game[]};
type Pick = {id: number; year: number; round: number; originalTeam: string; ownerTeam: string | null;
  originalPickNumber: number | null; pickNumber: number | null; status: string;
  protectionNotes: string | null; resolutionNotes: string | null; playerSlug: string | null; playerName: string | null; moraleBoost: boolean};
type Draft = {year: number; lottery: {ran: boolean; revealedCount: number; total: number;
  teams: {team: string; weight: number}[]; slots: {pickNumber: number; team: string}[]};
  picks: Pick[]; onTheClock: number | null; prospects: Prospect[]};
type Prospect = {id: number; scoutingRank: number; scoutingNotes: string | null; player: PlayerCard};
type FreeAgent = {id: number; status: "AVAILABLE" | "SIGNED" | "WITHDRAWN"; player: PlayerCard;
  allowedTeams: string[]; signedTeam: string | null; salaryCost: number | null; notes: string | null};
type Transaction = {id: number; kind: string; seasonYear: number; simDay: number; summary: string;
  teams: string[]; playerSlug: string | null; createdAt: string};
type PopularityChange = {id: number; seasonYear: number; previousValue: number;
  newValue: number; reason: string; createdAt: string};
```

On a player card, `openingSalaryCost` is the opening tier. `activeSalaryCost` is the effective contract charge or `null`. For a rostered player, `salaryCost` is that charge or zero if no contract applies, even if the profile lists a contract outside the current season. For an unrostered player, `salaryCost` is the opening tier.

Team pages separate holdings in `picks` from `unassignedPicks`, which lists unresolved rights with no owner by original team, including years without a draft class. In `Pick`, `originalPickNumber` comes from the published draft order and is normally null for later classes. `pickNumber` is the committee position and can be masked during the current lottery.

The player directory includes birth date, height, weight and draft year. A profile keeps the recorded prospect class in `bio.draftClassYear`. Its `bio.draftYear` and `bio.draftPickNumber` report the official selection and clear after a simulated selection is undone.

**`GET /api/status`**

```json
{"seasonYear":2026,"phase":"EXPANSION_DRAFT","simDay":0,"popularity":50,"tradeDeadlinePassed":false}
```

**`GET /api/schedule?day=41&limit=1`** on the same opening database, before scheduling

A newly generated regular-season day has eight games. With this limit its first page will contain one game and `nextOffset: 1`.

```json
{"seasonYear":2026,"day":41,"games":[],"nextOffset":null}
```

## League Office

Prefix the paths in this section with `/api/admin`. Mutation response shapes of the form `Write<T>` are `{"data":T,"auditId":41,"undoable":true}`. Audited mutations accept an optional `actorNote`. Audit entries include the public transaction fields plus `actorNote`, `before`, `after`, `hasSnapshot`, `revertsId`, and `rolledBackById`. `before` and `after` are nullable JSON values. The server checks the phase and eligibility when each queued write runs. Writes that take the Office write lock receive `SIMULATION_BUSY` during a simulation. The job cancellation endpoint stays available during a run and accepts only `{}`.

The Office sends the reviewed values with each applicable write. If another operator has changed them, the server rejects the request with HTTP 409. Refresh and review the change before retrying.

| Operation | Value from the last read |
| --- | --- |
| Start simulation | `planVersion` from the matching preview |
| Advance the phase or edit limits | `expectedSeasonYear` and the reviewed `expectedPhase` or `expectedSettings` |
| Review a draft decision | `expectedPickNumber` with the reviewed owner and status where applicable. For undo and reset, use the current `expectedSeasonYear` and reviewed audit IDs |
| Roll back a snapshot | `revision` from the complete impact preview |
| Approve a trade override | `validationVersion` from trade validation, which also returns `canSubmit` for pending trades |
| Save protections or undo a pick | `expectedPlayerSlugs` for the team or `expectedPickId` for the latest pick |
| Bid or close a listing | `expectedBidRound` from the listing’s `bidRound` |
| Edit a rotation, tactics or staff assignment | `expected` with the prior rotation rows (slug, rotationOrder, isStarter, targetMinutes), tactics or staff assignment, or null for an empty assignment |
| Release a player or amend a contract | `fromTeam` with the current team abbreviation |

### Dashboard, simulation, and phases

| Method and path | Body or query | Response |
| --- | --- | --- |
| GET `/overview` | | `{status: Status, pendingTrades, pendingBids, lastSimulation: Audit \| null, audit: (Audit & {recoverable: boolean})[]}` |
| POST `/simulate/preview` | `{"mode":"WEEK"}` | `{mode, fromDay, toDay, gameCount, upperBound, planVersion}` |
| POST `/simulate` | `{"mode":"WEEK","confirmed":true,"planVersion":"<preview.planVersion>"}` | 202 `SimulationJob` |
| GET `/simulate/:id` | | `SimulationJob` |
| POST `/simulate/:id/cancel` | `{}` | `SimulationJob`. Cancellation works during the run without the Office write lock and applies at the next batch boundary. |
| GET `/playoffs` | | `{seasonYear, games: Game[]}`, including unrevealed scores and newly scheduled matchups |
| POST `/playoffs/reveal` | `{"gameIds":[1313,1314]}` | `Write<{revealedGameIds:number[]}>` |
| POST `/phase/advance` | `{"confirmation":"ADVANCE","expectedPhase":"REGULAR_SEASON","expectedSeasonYear":2026}` | `Write<Status>` |

Preview first. Replace `<preview.planVersion>` with the returned string and send the same mode and any `seriesId`. The server requires this version. It covers the season, phase, schedule progress, mode, target series and planned span. Job responses omit it. On 409 `SIMULATION_PLAN_STALE`, show the new preview and obtain confirmation again.

For reveals, take 1–112 distinct game IDs from the admin playoffs response. The IDs above illustrate the first play-in finals following a 1,312-game schedule. Only unrevealed finals in the current stage qualify. The server processes them by day and ID. Include or first reveal earlier series games and the results that determine each matchup.

Simulation modes are `DAY`, `WEEK`, `TO_DEADLINE`, and `TO_END_OF_SEASON` in the regular season, `NEXT_GAME` and `FINISH_ROUND` in the play-in, and `NEXT_GAME`, `FINISH_SERIES`, `FINISH_ROUND`, and `FINISH_PLAYOFFS` in the playoffs. `FINISH_SERIES` accepts an optional `seriesId` on both simulation requests and otherwise selects the next scheduled series. `WEEK`, `FINISH_SERIES`, and `FINISH_ROUND` require `confirmed:true`. `TO_DEADLINE`, `TO_END_OF_SEASON`, and `FINISH_PLAYOFFS` require `"confirmation":"FINISH"`. With the deadline at the end of the regular season, the two regular-season finish modes reach the same day. A run automatically records a recovery snapshot before simulating. Job IDs are integers. Poll a running job every second. While a job runs, `completedBatches` advances. If `upperBound` is true, the planned game count and ending day are upper bounds because playoff series can end early. When the run commits, `completedGames` and `gameIds` report the committed games, and the response includes the stage, number of injuries, and completion details. The simulated champion is private until the Finals are revealed. Cancellation keeps completed batches and records the run even if cancelled before the first game.

The server holds the newest 64 jobs in memory. After eviction or restart a lookup can return 404. Use the audit log for completed runs and the snapshots list for recovery points. A retained job whose run was rolled back reports `FAILED` with `SIMULATION_ROLLED_BACK`, empty `gameIds` and a null `auditId`.

```ts
type SimulationJob = {
  id: number; mode: string; status: "RUNNING" | "COMPLETED" | "CANCELLED" | "FAILED";
  fromDay: number; toDay: number; gameCount: number; upperBound: boolean; completedGames: number; completedBatches: number;
  gameIds: number[]; auditId: number | null;
  stage: "REGULAR_SEASON" | "PLAY_IN" | "PLAYOFFS" | null; injuries: number | null;
  completion: {stageCompleted: boolean; completedSeriesIds: number[]; completedRounds: string[];
    seasonCompleted: boolean; championTeamId: number | null} | null;
  error: {code: string; message: string; details: unknown} | null;
};
```

Regular-season previews can report zero games when the requested days are idle. A completed job reports the first and last days on which games ran. A job that advanced only idle days reports the calendar range it processed.

Phase advance checks that required picks, games, and reveals have finished. The opening run goes from expansion to the 2026 NBA draft and then the regular season. Later years open with offseason, lottery, draft, and free agency before scheduling the regular season. Opening a regular season requires an active contract for every rostered player and at least five healthy players per team. Advancing out of a completed season carries forward unsigned free agents with their team restrictions and creates unrestricted listings for newly expired contracts.

### Trades

Use the signed Joint Private Directive (JPD) to confirm the trade participants and assets. This validation example uses the opening database during expansion, before Toronto signs.

```json
{"participants":[{"team":"LAL","signed":true},{"team":"TOR","signed":false}],"assets":[{"fromTeam":"LAL","toTeam":"TOR","playerSlug":"lebron-james"},{"fromTeam":"TOR","toTeam":"LAL","playerSlug":"scottie-barnes"}]}
```

| Method and path | Body or query | Response |
| --- | --- | --- |
| GET `/trades` | `status?, limit?, offset?` | `{trades: Trade[], nextOffset}` |
| GET `/trades/:id` | | `Trade` |
| POST `/trades/validate` | Trade request above | `TradeValidation` |
| POST `/trades` | Trade request above | 201 `Write<Trade>` |
| POST `/trades/approve` | Trade request with optional `overrideReason` and `validationVersion` | 201 `Write<Trade & {checklist: TradeAsset[]}>` |
| POST `/trades/:id/approve` | `{"signatures":["LAL","TOR"],"overrideReason":"League Office ruling","validationVersion":"<validationVersion>"}`, fields optional | `Write<Trade & {checklist: TradeAsset[]}>` |
| POST `/trades/:id/reject` | `{"reason":"JPD withdrawn"}`, reason optional | `Write<Trade>` |
| POST `/trades/:id/revert` | `{"reason":"Incorrect pick recorded"}` | `Write<Trade>` |

`Trade` contains the request fields plus `id`, `seasonYear`, `status` (`PENDING`, `APPROVED`, `REJECTED`, `REVERTED`), `decisionNotes`, `createdAt`, `decidedAt`, and `revertedAt`. Each `TradeAsset` has exactly one of `playerSlug` and `pickId`. A request accepts 1–64 assets. Player assets in responses also include `playerName`. Pick assets include `year`, `round`, and `originalTeam` in responses. A trade requires two or three distinct participating teams with assets moving between them. Validation shows cap, individual salary, roster, asset ownership, deadline and signature issues. Approval revalidates all rules against the current league state. Direct approval and roster transfers commit together. Undo removes a directly approved trade or restores a previously saved trade to Pending. An existing cap or roster violation only blocks a trade if that trade makes it worse. Approval accepts a non-empty `overrideReason` when every reported issue concerns team cap or roster size. Required signatures, ownership, the individual salary limit, the five-healthy-player floor during playable phases, and the deadline still apply. The deadline closes new submissions and approvals. Season completion rejects remaining pending trades. The audit entry and public transaction record the override reason. Reversal requires an approved trade from the current season. It rechecks phase, asset eligibility, salary, and roster limits, and skips the ordinary deadline check. It restores saved rotation fields when the original slots are open and the rotation fits the starter and minutes limits.

```json
{"valid":false,"canSubmit":false,"validationVersion":"d7ddafa2834d713d6aae1ac0ea8e557c1469ebd35e52c1d792f3074f0d1697a5","issues":[{"code":"INVALID_PHASE","message":"Assets cannot be moved by trade in this phase.","team":null,"overridable":false},{"code":"MISSING_SIGNATURE","message":"TOR has not signed.","team":"TOR","overridable":false}],"teams":[{"team":"LAL","capBefore":33,"capAfter":33,"salaryCap":45,"rosterBefore":15,"rosterAfter":15,"rosterMin":12,"rosterMax":15},{"team":"TOR","capBefore":29,"capAfter":29,"salaryCap":45,"rosterBefore":15,"rosterAfter":15,"rosterMin":12,"rosterMax":15}]}
```

### Expansion, lottery, and draft

| Method and path | Body or query | Response |
| --- | --- | --- |
| GET `/expansion` | | `Expansion` |
| PUT `/expansion/protections/:team` | `{"playerSlugs":["player-a","player-b","player-c","player-d","player-e","player-f","player-g","player-h"]}` | `Write<Expansion>` |
| POST `/expansion/lock` | `{}` | `Write<Expansion>` |
| POST `/expansion/coin-toss` | `{}` | `Write<Expansion>` |
| POST `/expansion/picks` | `{"playerSlug":"player-i","team":"SEA"}` | 201 `Write<Expansion>` |
| POST `/expansion/picks/undo` | `{"expectedPickId":24}` | `Write<Expansion>` |
| GET `/draft` | | `OfficeDraft` with private lottery slots, unrevealed pick positions, per-team `caps` and completed draft `actions` |
| POST `/lottery/run` | `{"expectedSeasonYear":2027}` | `Write<Draft>` |
| POST `/lottery/reveal` | `{"count":1,"expectedRevealedCount":0,"expectedSeasonYear":2027}`, count defaults to 1 | `Write<Draft>` |
| PUT `/draft/order` | `{"expansionPicks":[{"team":"SEA","round":1,"pickNumber":16},{"team":"LVJ","round":1,"pickNumber":24},{"team":"SEA","round":2,"pickNumber":48},{"team":"LVJ","round":2,"pickNumber":56}]}` | `Write<Draft>` |
| PATCH `/draft/picks/:id` | `{"expectedStatus":"UNRESOLVED","status":"AVAILABLE","ownerTeam":"LAL","reason":"Protection conveyed"}` | `Write<Pick>` |
| POST `/draft/picks/:id/select` | `{"prospectId":41,"expectedOwnerTeam":"LAL","expectedPickNumber":1,"moraleBoost":true}` | `Write<Draft>` |
| POST `/draft/picks/undo` | `{"expectedSeasonYear":2027,"expectedAuditId":42}` | `Write<Draft>` |
| POST `/draft/reset` | `{"confirmation":"RESET","expectedSeasonYear":2027,"expectedAuditIds":[42,39]}` | `Write<Draft>` |

`Expansion` contains `seasonYear`, nullable `firstTeam`, `onTheClock`, `protectionsLockedAt`, and `completedAt`; `protections` entries `{team,playerSlugs:string[]}`; `available` player cards; and `picks` entries `{id,pickNumber,fromTeam,toTeam,playerSlug,playerName,pickedAt}`. Pick submissions require the current team on the clock. Thirty existing teams protect eight players each and lose at most one player. The 24 selections alternate between the two expansion teams. Locking requires at least one eligible unprotected player per existing team. Both expansion teams must still be able to fill 12 slots from distinct source teams within roster and salary limits. Selections and settings edits must preserve feasibility too.

The engine derives the lottery seed from the stored season seed. Reveals advance from the bottom of the lottery to the top. In 2026, after expansion, the dais compares SEA and LVJ roster strength and generally assigns the weaker roster earlier picks (Mechanics Guide, NBA Draft, and Character Guide, Seattle and Las Vegas). The sample numbers are illustrative. The server checks positions and preserves the existing teams' published order. The strength assessment is manual. Supply the reviewed status for every ruling. During the draft, a future unresolved pick may become available with a confirmed owner. Adjudicate a current unresolved pick by setting `AVAILABLE` with a known owner or `FORFEITED` without an owner. Pass an available pick on the clock by sending `{"expectedStatus":"AVAILABLE","expectedOwnerTeam":"LAL","status":"FORFEITED","reason":"The team passed"}` to the same endpoint. A passed pick retains its owner on the board. For selection, use `Draft.onTheClock` (the pick ID) in the URL and the correct class’s `prospects[].id` as `prospectId`. The board position, player ID and player slug cannot substitute for those values. The office resolves roster and cap violations before opening the regular season. Undo targets the latest selection, pass, or untouched adjudication in the active draft. Reset reverses selections, passes, and adjudicated forfeitures. Both protect later changes that depend on a drafted player or restored pick.

### Free agency, teams, and league settings

| Method and path | Body or query | Response |
| --- | --- | --- |
| GET `/free-agent-candidates` | | `{players: {slug, name}[]}` for eligible announcements |
| GET `/free-agents` | | `{seasonYear, freeAgents: (FreeAgent & {bidRound: number, attemptsUsed: Record<string, number>, bids: Bid[]})[]}` |
| POST `/free-agents` | `{"playerSlug":"player-a","allowedTeams":["SEA","LVJ"],"notes":"West Coast preference"}` | 201 `Write<FreeAgent>` |
| POST `/free-agents/:id/bids` | `{"expectedBidRound":1,"team":"SEA","salaryCost":3,"notes":"Second offer"}` | 201 `Write<Bid>` |
| POST `/free-agents/:id/reject` | `{"bidId":13,"reason":"Offer declined"}`, reason optional | `Write<Bid>` |
| POST `/free-agents/:id/award` | `{"bidId":13,"reason":"Player accepted"}`, reason optional | `Write<FreeAgent>` |
| POST `/free-agents/:id/close` | `{"expectedBidRound":1,"reason":"Player declined"}`, reason optional | `Write<FreeAgent>` |
| POST `/players/:slug/release` | `{"fromTeam":"LAL","reason":"Roster movement"}` | `Write<FreeAgent>` |
| PATCH `/teams/:team/roster` | `{"playerSlug":"lebron-james","fromTeam":"LAL","reason":"Corrected roster assignment"}` | `Write<RosterPlayer[]>` for the destination roster |
| PUT `/teams/:team/rotation` | `{"players":[...]}` with the complete roster | `Write<RosterPlayer[]>` |
| PATCH `/players/:slug/contract` | `{"fromTeam":"LAL","salaryCost":3,"status":"EXPIRING","endSeasonYear":2027,"reason":"League ruling"}` | `Write<Contract>` |
| PUT `/teams/:team/tactics` | `{"pace":1,"threePointEmphasis":2,"defensiveFocus":"PERIMETER","loadManagement":1,"developmentPlan":"SHOOTING","notes":null}` | `Write<Tactics>` |
| PUT `/teams/:team/staff/:role` | `{"name":"Alex Tran","quality":7,"plan":"Reduce back-to-back minutes"}` | `Write<Staff>` |
| GET `/settings` | | `Settings` |
| PATCH `/settings` | `{"expectedSeasonYear":2026,"expectedSettings":{"salaryCap":45,"maxIndividualSalary":4},"salaryCap":47,"maxIndividualSalary":5,"confirmation":"CAPS","reason":"League vote"}` | `Write<Settings>` |
| POST `/popularity` | `{"value":56,"reason":"Delegates approved the playoff event"}` | `Write<PopularityChange>` |

`Bid` has `id`, `team`, `attempt`, `salaryCost`, `status`, `notes`, `createdAt`, `decidedAt`, `capRoomAfter`, and `valid`. Empty `allowedTeams` means unrestricted. Each team can bid at most twice per player per season. A second offer in the same round requires a higher competing bid and withdraws the previous offer. Settled offers have null `capRoomAfter`. Re-listing starts a new round in the bid table, and prior attempts count against the same allowance. Earlier bids remain in the audit log. Bid status is `PENDING`, `APPROVED`, `REJECTED`, or `WITHDRAWN`. Only a pending bid that passes the availability, team eligibility, salary, cap, and roster checks can have `valid: true`. The Office can announce listings and set restrictions in `OFFSEASON` and list, bid, reject, award, and close in `FREE_AGENCY`. Rejection settles the chosen pending bid in the current round and preserves the attempt count. The seeded 2026 listings carry forward into the 2027 negotiation window. To change restrictions on an open listing during `OFFSEASON`, resubmit it with `allowedTeams` before any bids. During `FREE_AGENCY`, close and re-list. A duplicate open listing in that phase returns 409. Award uses the same availability, eligibility, and capacity rules as `valid`, signs at the bid salary, and settles all other offers. Release opens a listing for the next bidding window and is also available during the draft. A regular-season release must occur before the deadline and preserve the roster minimum and five-healthy-player floor.

Roster corrections move a rostered player with their existing contract and require the expected source team, a reason, and room on both rosters. Rotation writes stay available in the play-in and playoffs. Send the complete current roster. Each `rotationOrder` can be null, and supplied orders must be unique integers from 1 through the current roster maximum. Use at most five starters and nullable target minutes from 0 to 48, with at most 240 total assigned minutes. The Office sends the previous value as `expected` on rotation, tactics and staff writes. For rotations send the original roster order with only `slug`, `rotationOrder`, `isStarter` and `targetMinutes`. For tactics and staff use the previous object or null. Staff plans are public. Contract amendments and settings changes require a reason.

Contracts use `ACTIVE` or `EXPIRING`. The latter requires an `endSeasonYear`. A supplied end year must be at least the later of the start and current years, up to 9999. Either status uses the inclusive year range to determine eligibility. A contract ending in 2027 still covers 2027–28. Use `ACTIVE` with a null end year for an open-ended contract.

Tactics accepts pace and three-point emphasis from −2 to 2, load management from 0 to 2, defensive focus `BALANCED`, `PERIMETER`, or `INTERIOR`, and development plans `BALANCED`, `SHOOTING`, `PLAYMAKING`, `DEFENSE`, or `REBOUNDING`. Staff roles are `HEAD_COACH`, `DEVELOPMENT`, and `NUTRITION`; quality is 0 through 10.

`Settings` contains `seasonYear`, `salaryCap`, `maxIndividualSalary`, `rosterMin`, and `rosterMax`. Settings can patch any of the four limits. Every supplied setting must be an integer, and the request must change at least one value. Cap and individual maximum edits require `CAPS`. The salary cap (1–1,000) and individual maximum (1 through the cap) apply only to the current season. Roster bounds apply league-wide across seasons and must satisfy `5 ≤ rosterMin ≤ rosterMax ≤ 100`. The cap must cover at least one salary unit per required roster spot. Move assigned slots above a proposed maximum first to avoid `ROTATION_LIMIT`. Popularity is an integer from 0 to 100.

To assemble a rotation request, start with every player in the `roster` array returned by `GET /api/teams/LAL`. Update the intended entries and check the total minutes and starter count before sending the body to `PUT /api/admin/teams/LAL/rotation`. Each element of `players` is a single roster entry.

```ts
const minutesBySlug = new Map([["lebron-james", 34]]);
const body = {
  players: roster.map(({ slug, rotationOrder, isStarter, targetMinutes }) => ({
    playerSlug: slug,
    rotationOrder,
    isStarter,
    targetMinutes: minutesBySlug.get(slug) ?? targetMinutes,
  })),
};
```

### Audit, snapshots, and recovery

| Method and path | Body or query | Response |
| --- | --- | --- |
| GET `/audit` | `kind?, team?, limit?, offset?` | `{entries: (Audit & {recoverable: boolean})[], latestId, nextOffset}`, newest first |
| GET `/snapshots` | `limit?, offset?` | `{snapshots: (Audit & {recoverable: boolean})[], nextOffset}` |
| POST `/snapshots` | `{"reason":"Before league vote"}` | 201 `Write<Audit>` |
| GET `/snapshots/:id` | `limit?, offset?` | `{revision: number, snapshot: Audit & {recoverable: boolean}, affectedEntries: Audit[], reactivatedEntries: Audit[], nextOffset}` |
| POST `/snapshots/:id/rollback` | `{"confirmation":"ROLLBACK","reason":"Undo incorrect season setup","revision":42}` | `Write<Status>` |
| POST `/audit/:id/undo` | `{}` | `Write<Status>`, for the latest active non-manual audit entry if its snapshot is available |
| GET `/dump` | | SQLite download, `Content-Type: application/vnd.sqlite3` and an attachment filename |

Manual snapshots capture the state at creation. League Office writes save the state before each change. Generic Undo targets the latest active audit entry excluding `SNAPSHOT_CREATED` and generated `INJURY_EDIT` notices with `after.sourceAuditId`. Use `latestId` from `/audit` to identify the target. If a newer write changes the target, Undo returns 409 `STALE_UNDO`. Undo requires the target entry's snapshot file. A later active write blocks generic undo of an older entry. Explicit rollback can use an older available recovery point after preview and confirmation. The draft, expansion, and trade controls can also reverse their own actions. State-changing writes return `undoable:true` when they create a recovery point. Manual snapshot creation returns `undoable:false`. Rollback preserves the audit log and marks superseded entries. The transaction feed hides entries that an active reversal supersedes. Snapshot preview paginates the audit entries that the restore would discard or reactivate. Check that every page reports the same `revision` and send it with explicit rollback. If an intervening write changes the impact, the server returns 409 `ROLLBACK_IMPACT_CHANGED`. Review the refreshed impact before retrying.

A missing file or invalid key yields `recoverable:false` and rollback returns 404. Listing checks file availability only. Even a `recoverable:true` entry can fail preview or rollback with 409 `SNAPSHOT_INVALID` if its contents are corrupt.

For a dump, follow `Retry-After`. An active download returns `Retry-After: 30`. After it finishes, the cooldown reports the rounded-up seconds remaining until 30 seconds after the previous start. The stream closes if a write stalls for 15 seconds.

The dashboard and unfiltered audit list show staff actions. Filter by `INJURY_EDIT` to see generated injury notices separately. Audit filters distinguish pending, approved, rejected, and reverted trades. Bids use `FREE_AGENT_BID`, closed listings use `FREE_AGENT_CLOSED`, postseason reveals use `POSTSEASON_REVEAL`, and manual snapshots use `SNAPSHOT_CREATED`.

Recovery files live in `SNAPSHOT_DIR`, which defaults to `.nba-snapshots` next to `DB_PATH`. Use a separate directory for each league. Pruning can remove files another database still references. The server retains the latest change for Undo and the 16 newest recovery points from manual snapshots, simulations, phase changes, settings edits, draft resets, and rollbacks. Set `SNAPSHOT_LIMIT` to change the recovery point count. Pruning removes the snapshot reference and file while retaining the audit entry. A database backup carries the audit references. Recovery also needs their private checkpoint files. A keep rollout carries forward available checkpoints from current and legacy directories and clears unavailable references. A standalone database restore without its companion files can lose Undo history. See [backup and recovery](infra.md#backup-and-recovery).
