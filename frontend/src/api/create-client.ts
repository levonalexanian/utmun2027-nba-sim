import {
  ApiError,
  invalidResponse,
  isRecord,
  type Query,
  type RequestOptions,
  type Transport,
} from "./transport";
import {
  auditKinds,
  defensiveFocuses,
  developmentPlans,
  gameStages,
  leaderStats,
  phaseOrder,
  playerPools,
  positions,
  staffRoles,
} from "./types";
import type {
  Audit,
  AuditKind,
  Bid,
  Contract,
  ContractPatch,
  FreeAgentList,
  LeaderStat,
  Draft,
  Expansion,
  FreeAgent,
  Game,
  GameDetail,
  Leaders,
  OfficeDraft,
  OfficeFreeAgent,
  Overview,
  Pick,
  PlayerCard,
  PlayerDetail,
  Playoffs,
  Popularity,
  PopularityChange,
  Rotation,
  RosterPlayer,
  Schedule,
  Settings,
  SimulationJob,
  SimulationMode,
  SimulationPreview,
  SimulationSelection,
  SnapshotPreview,
  Staff,
  Standings,
  Status,
  Tactics,
  Team,
  TeamDetail,
  Trade,
  TradeAsset,
  TradeRequest,
  TradeValidation,
  Transaction,
  Write,
} from "./types";

const key = encodeURIComponent;

export type Pagination = Partial<
  Record<"limit" | "offset", number | undefined>
>;
type SeasonalPage = Pagination & { season?: number | undefined };
type ScheduleQuery = SeasonalPage & {
  day?: number | undefined;
  team?: string | undefined;
  stage?: Game["stage"] | undefined;
};
type PlayerQuery = Pagination & {
  q?: string;
  team?: string | undefined;
  position?: (typeof positions)[number] | undefined;
  pool?: (typeof playerPools)[number] | undefined;
};
type LeaderQuery = Pagination & { stat?: LeaderStat; season?: number };
type TransactionQuery = Pagination & { team?: string; kind?: AuditKind | "" };
type TradeQuery = Pagination & { status?: Trade["status"] | "" };

function optionalText(value: string | null | undefined) {
  const trimmed = value?.trim();
  if (trimmed) return trimmed;
}

export function tradeBody({ participants, assets, notes }: TradeRequest) {
  return {
    participants,
    assets: assets.map(({ fromTeam, toTeam, playerSlug, pickId }) => ({
      fromTeam,
      toTeam,
      playerSlug,
      pickId,
    })),
    notes: optionalText(notes),
  };
}

type Check = (value: unknown) => boolean;
const integer = Number.isSafeInteger;
const id: Check = (value) =>
  typeof value === "number" && integer(value) && value > 0;
const string: Check = (value) => typeof value === "string";
const boolean: Check = (value) => typeof value === "boolean";
const nullable =
  (check: Check): Check =>
  (value) =>
    value === null || check(value);
const optional =
  (check: Check): Check =>
  (value) =>
    value === undefined || check(value);
const list =
  (check: Check): Check =>
  (value) =>
    Array.isArray(value) && value.every(check);
const choice =
  (...choices: string[]): Check =>
  (value) =>
    typeof value === "string" && choices.includes(value);
function object(fields: Record<string, Check>): Check {
  const checks = Object.entries(fields);
  return (value) =>
    isRecord(value) && checks.every(([key, check]) => check(value[key]));
}

const textOrNull = nullable(string);
const intOrNull = nullable(integer);
const conference = choice("EAST", "WEST");
const validStatus = object({
  seasonYear: integer,
  simDay: integer,
  popularity: integer,
  tradeDeadlinePassed: boolean,
  phase: choice(...phaseOrder),
});
const team = {
  id,
  abbreviation: string,
  name: string,
  gmName: string,
  division: string,
  conference,
  isExpansion: boolean,
};
const standing = object({
  team: string,
  seed: integer,
  playoffSeed: intOrNull,
  wins: integer,
  losses: integer,
  winPct: nullable(Number.isFinite),
  gamesBack: Number.isFinite,
  homeWins: integer,
  homeLosses: integer,
  awayWins: integer,
  awayLosses: integer,
  lastTenWins: integer,
  lastTenLosses: integer,
  streak: textOrNull,
});
const groups = { conference, teams: list(standing) };
const game = object({
  id,
  seasonYear: integer,
  day: integer,
  stage: choice(...gameStages),
  status: choice("SCHEDULED", "FINAL"),
  homeTeam: string,
  awayTeam: string,
  homeScore: intOrNull,
  awayScore: intOrNull,
  revealed: boolean,
  overtimePeriods: integer,
  playInSlot: textOrNull,
  seriesId: intOrNull,
  seriesGameNumber: intOrNull,
});
const games = list(game);
const statistics = {
  minutes: Number.isFinite,
  points: integer,
  rebounds: integer,
  offensiveRebounds: integer,
  defensiveRebounds: integer,
  assists: integer,
  steals: integer,
  blocks: integer,
  turnovers: integer,
  fouls: integer,
  fieldGoalsMade: integer,
  fieldGoalsAttempted: integer,
  threesMade: integer,
  threesAttempted: integer,
  freeThrowsMade: integer,
  freeThrowsAttempted: integer,
};
const totals = { ...statistics, plusMinus: integer };
const line = object({
  ...totals,
  playerSlug: string,
  playerName: string,
  isStarter: boolean,
  dnpReason: textOrNull,
});
const box = object({
  team: string,
  totals: nullable(object(totals)),
  lines: list(line),
});
const card = {
  id,
  slug: string,
  name: string,
  position: string,
  secondaryPosition: textOrNull,
  team: textOrNull,
  jerseyNumber: textOrNull,
  salaryCost: integer,
  activeSalaryCost: intOrNull,
  openingSalaryCost: integer,
  draftYear: optional(intOrNull),
  birthDate: optional(textOrNull),
  heightInches: optional(intOrNull),
  weightLbs: optional(intOrNull),
  injured: boolean,
  freeAgent: boolean,
  prospect: boolean,
};
const player = object(card);
const roster = list(
  object({
    ...card,
    rotationOrder: intOrNull,
    isStarter: boolean,
    targetMinutes: intOrNull,
    overall: intOrNull,
  }),
);
const contract = object({
  status: choice("ACTIVE", "EXPIRING"),
  salaryCost: integer,
  startSeasonYear: integer,
  endSeasonYear: intOrNull,
});
const seasonStats = object({
  ...statistics,
  seasonYear: integer,
  games: integer,
  starts: integer,
});
const tactics = object({
  pace: integer,
  threePointEmphasis: integer,
  defensiveFocus: choice(...defensiveFocuses),
  loadManagement: integer,
  developmentPlan: choice(...developmentPlans),
  notes: textOrNull,
});
const staff = object({
  role: choice(...staffRoles),
  name: textOrNull,
  quality: integer,
  plan: textOrNull,
});
const pick = object({
  id,
  year: integer,
  round: integer,
  originalTeam: string,
  ownerTeam: textOrNull,
  originalPickNumber: intOrNull,
  pickNumber: intOrNull,
  status: choice("AVAILABLE", "UNRESOLVED", "USED", "FORFEITED"),
  protectionNotes: textOrNull,
  resolutionNotes: textOrNull,
  playerSlug: textOrNull,
  playerName: textOrNull,
  moraleBoost: boolean,
});
const draftFields = {
  year: integer,
  picks: list(pick),
  onTheClock: intOrNull,
  prospects: list(
    object({ id, scoutingRank: integer, scoutingNotes: textOrNull, player }),
  ),
  lottery: object({
    ran: boolean,
    revealedCount: integer,
    total: integer,
    teams: list(object({ team: string, weight: Number.isFinite })),
    slots: list(object({ pickNumber: integer, team: string })),
  }),
};
const draft = object(draftFields);
const cap = object({
  maxIndividualSalary: integer,
  maxStarters: integer,
  regulationMinutes: integer,
  used: integer,
  limit: integer,
  room: integer,
  rosterCount: integer,
  rosterMin: integer,
  rosterMax: integer,
});
const officeDraft = object({
  ...draftFields,
  actions: list(object({ id, auditId: id, kind: choice(...auditKinds) })),
  caps: (value) => isRecord(value) && Object.values(value).every(cap),
});
const expansion = object({
  seasonYear: integer,
  firstTeam: textOrNull,
  onTheClock: textOrNull,
  protectionsLockedAt: textOrNull,
  completedAt: textOrNull,
  protections: list(object({ team: string, playerSlugs: list(string) })),
  available: list(player),
  picks: list(
    object({
      id,
      pickNumber: integer,
      fromTeam: string,
      toTeam: string,
      playerSlug: string,
      playerName: string,
      pickedAt: string,
    }),
  ),
});
const freeAgent = {
  id,
  status: choice("AVAILABLE", "SIGNED", "WITHDRAWN"),
  player,
  allowedTeams: list(string),
  signedTeam: textOrNull,
  salaryCost: intOrNull,
  notes: textOrNull,
};
const bid = object({
  id,
  team: string,
  attempt: integer,
  salaryCost: integer,
  status: choice("PENDING", "APPROVED", "REJECTED", "WITHDRAWN"),
  notes: textOrNull,
  createdAt: string,
  decidedAt: textOrNull,
  capRoomAfter: intOrNull,
  valid: boolean,
});
const transaction = {
  id,
  kind: choice(...auditKinds),
  seasonYear: integer,
  simDay: integer,
  summary: (value: unknown) => typeof value === "string" && !!value.trim(),
  teams: list(string),
  playerSlug: textOrNull,
  createdAt: string,
};
const transactions = list(object(transaction));
const present: Check = (value) => value !== undefined;
const entry = {
  ...transaction,
  actorNote: textOrNull,
  before: present,
  after: present,
  hasSnapshot: boolean,
  revertsId: intOrNull,
  rolledBackById: intOrNull,
};
const audit = object(entry);
const recoveryEntry = object({ ...entry, recoverable: boolean });
const auditPage = object({
  entries: list(recoveryEntry),
  latestId: integer,
  nextOffset: intOrNull,
});
const popularityChange = object({
  id,
  seasonYear: integer,
  previousValue: integer,
  newValue: integer,
  reason: string,
  createdAt: string,
});
const settings = object({
  seasonYear: integer,
  salaryCap: integer,
  maxIndividualSalary: integer,
  rosterMin: integer,
  rosterMax: integer,
});
const round = choice(
  "FIRST_ROUND",
  "CONFERENCE_SEMIFINALS",
  "CONFERENCE_FINALS",
  "FINALS",
);
const span = {
  mode: choice(
    "DAY",
    "WEEK",
    "TO_DEADLINE",
    "TO_END_OF_SEASON",
    "NEXT_GAME",
    "FINISH_SERIES",
    "FINISH_ROUND",
    "FINISH_PLAYOFFS",
  ),
  fromDay: integer,
  toDay: integer,
  gameCount: integer,
  upperBound: boolean,
};
const job = object({
  ...span,
  id,
  status: choice("RUNNING", "COMPLETED", "CANCELLED", "FAILED"),
  completedGames: integer,
  completedBatches: integer,
  gameIds: list(id),
  auditId: intOrNull,
  stage: nullable(choice(...gameStages)),
  injuries: intOrNull,
  error: nullable(object({ code: string, message: string, details: present })),
  completion: nullable(
    object({
      stageCompleted: boolean,
      completedSeriesIds: list(id),
      completedRounds: list(round),
      seasonCompleted: boolean,
      championTeamId: intOrNull,
    }),
  ),
});
const assets = list(object({ fromTeam: string, toTeam: string }));
const trade = {
  id,
  seasonYear: integer,
  status: choice("PENDING", "APPROVED", "REJECTED", "REVERTED"),
  participants: list(object({ team: string, signed: boolean })),
  assets,
  notes: textOrNull,
  decisionNotes: textOrNull,
  createdAt: string,
  decidedAt: textOrNull,
  revertedAt: textOrNull,
};
const tradeValidation = object({
  valid: boolean,
  canSubmit: boolean,
  validationVersion: string,
  issues: list(
    object({
      code: string,
      message: string,
      team: textOrNull,
      overridable: boolean,
    }),
  ),
  teams: list(
    object({
      team: string,
      capBefore: integer,
      capAfter: integer,
      salaryCap: integer,
      rosterBefore: integer,
      rosterAfter: integer,
      rosterMin: integer,
      rosterMax: integer,
    }),
  ),
});
const teamDetail = object({
  team: object(team),
  standing,
  roster,
  picks: list(pick),
  unassignedPicks: optional(list(pick)),
  tactics: nullable(tactics),
  staff: list(staff),
  recentGames: games,
  transactions,
  cap,
});
const playerDetail = object({
  player,
  bio: object({
    draftYear: intOrNull,
    draftClassYear: optional(intOrNull),
    draftPickNumber: intOrNull,
    yearsPro: integer,
    birthDate: textOrNull,
    heightInches: intOrNull,
    weightLbs: intOrNull,
    country: textOrNull,
    college: textOrNull,
    previousTeam: textOrNull,
    salary2025Usd: intOrNull,
    noHistoryReason: textOrNull,
  }),
  ratings: nullable(
    object({ overall: integer, basis: choice("NBA_STATS", "PROJECTION") }),
  ),
  contract: nullable(contract),
  historicalStats: list(seasonStats),
  currentSeasonStats: nullable(seasonStats),
  seasonStats: list(seasonStats),
  gameLog: list(object({ game, team: string, line })),
});
const playoffs = object({
  seasonYear: integer,
  playIn: games,
  series: list(
    object({
      id,
      slot: string,
      round,
      conference: nullable(conference),
      higherSeedTeam: string,
      lowerSeedTeam: string,
      higherSeed: intOrNull,
      lowerSeed: intOrNull,
      higherSeedWins: integer,
      lowerSeedWins: integer,
      winnerTeam: textOrNull,
      revealed: boolean,
      games,
    }),
  ),
});

const validStandings = object({
  seasonYear: integer,
  conferences: list(object(groups)),
  divisions: list(object({ ...groups, division: string })),
});
const validSchedule = object({
  seasonYear: integer,
  day: intOrNull,
  games,
  nextOffset: intOrNull,
});
const validGameDetail = object({
  game,
  home: box,
  away: box,
  injuries: list(
    object({
      playerSlug: string,
      playerName: string,
      description: string,
      gamesOut: integer,
    }),
  ),
});
const validLeaders = object({
  seasonYear: integer,
  stat: choice(...leaderStats),
  minGames: integer,
  leaders: list(
    object({ rank: integer, player, games: integer, value: Number.isFinite }),
  ),
});
const validFreeAgentList = object({
  maxIndividualSalary: integer,
  seasonYear: integer,
  freeAgents: list(object(freeAgent)),
});
const feed = object({
  seasonYear: integer,
  transactions,
  nextOffset: intOrNull,
});
const validPopularity = object({
  value: integer,
  history: list(popularityChange),
  nextOffset: intOrNull,
});
const validSimulationPreview = object({
  ...span,
  planVersion: (value) => typeof value === "string" && !!value.trim(),
});
const validOverview = object({
  status: validStatus,
  pendingTrades: integer,
  pendingBids: integer,
  lastSimulation: nullable(audit),
  audit: list(recoveryEntry),
});
const tradePage = object({
  trades: list(object(trade)),
  nextOffset: intOrNull,
});
const officeAgents = object({
  seasonYear: integer,
  freeAgents: list(
    object({
      ...freeAgent,
      bidRound: id,
      attemptsUsed: isRecord,
      bids: list(bid),
    }),
  ),
});
export function createClient(transport: Transport) {
  async function request<T>(path: string, options: RequestOptions) {
    if (options.signal) return transport<T>(path, options);
    const controller = new AbortController();
    const timeout = new DOMException("The request timed out.", "TimeoutError");
    const timer = setTimeout(() => {
      controller.abort(timeout);
    }, 30_000);
    try {
      return await Promise.race([
        transport<T>(path, { ...options, signal: controller.signal }),
        new Promise<never>((_, reject) => {
          controller.signal.addEventListener(
            "abort",
            () => {
              reject(timeout);
            },
            { once: true },
          );
        }),
      ]);
    } finally {
      clearTimeout(timer);
    }
  }

  function get<T>(
    validate: Check,
    path: string,
    query?: Query,
    signal?: AbortSignal,
  ) {
    return request<T>(path, { query, signal, validate });
  }
  return {
    status: (signal?: AbortSignal) =>
      get<Status>(validStatus, "/status", undefined, signal),
    async teams(signal?: AbortSignal) {
      type TeamList = (Team & { wins: number })[];
      const response = await get<{ teams: TeamList }>(
        object({ teams: list(object({ ...team, wins: integer })) }),
        "/teams",
        undefined,
        signal,
      );
      return response.teams;
    },
    standings: (
      signal?: AbortSignal,
      query?: { season?: number | undefined },
    ) => get<Standings>(validStandings, "/standings", query, signal),
    schedule: (query?: ScheduleQuery, signal?: AbortSignal) =>
      get<Schedule>(validSchedule, "/schedule", query, signal),
    game: (id: string, signal?: AbortSignal) =>
      get<GameDetail>(validGameDetail, `/games/${key(id)}`, undefined, signal),
    team: (abbr: string, signal?: AbortSignal) =>
      get<TeamDetail>(teamDetail, `/teams/${key(abbr)}`, undefined, signal),
    players: (query?: PlayerQuery, signal?: AbortSignal) =>
      get<{ players: PlayerCard[]; nextOffset: number | null }>(
        object({ players: list(player), nextOffset: intOrNull }),
        "/players",
        query,
        signal,
      ),
    player: (slug: string, signal?: AbortSignal) =>
      get<PlayerDetail>(
        playerDetail,
        `/players/${key(slug)}`,
        undefined,
        signal,
      ),
    leaders: (query?: LeaderQuery, signal?: AbortSignal) =>
      get<Leaders>(validLeaders, "/leaders", query, signal),
    playoffs: (signal?: AbortSignal) =>
      get<Playoffs>(playoffs, "/playoffs", undefined, signal),
    draft: (signal?: AbortSignal) =>
      get<Draft>(draft, "/draft", undefined, signal),
    freeAgents: (signal?: AbortSignal) =>
      get<FreeAgentList>(validFreeAgentList, "/free-agents", undefined, signal),
    transactions: (
      query?: TransactionQuery & { season?: number | undefined },
      signal?: AbortSignal,
    ) =>
      get<{
        seasonYear: number;
        transactions: Transaction[];
        nextOffset: number | null;
      }>(feed, "/transactions", query, signal),
    popularity: (signal?: AbortSignal, query?: SeasonalPage) =>
      get<Popularity>(validPopularity, "/popularity", query, signal),
    office(token: string, unauthorized?: () => void, session?: AbortSignal) {
      async function admin<T>(
        validate: Check,
        path: string,
        options: RequestOptions = {},
      ) {
        const signal =
          session && options.signal
            ? AbortSignal.any([session, options.signal])
            : (session ?? options.signal);
        signal?.throwIfAborted();
        try {
          const response = await request<T>(`/admin${path}`, {
            ...options,
            signal,
            token,
            validate,
          });
          signal?.throwIfAborted();
          return response;
        } catch (error) {
          signal?.throwIfAborted();
          if (error instanceof ApiError && error.status === 401)
            unauthorized?.();
          throw error;
        }
      }
      async function write<T>(
        data: Check,
        path: string,
        body?: object,
        method: RequestOptions["method"] = "POST",
      ) {
        return admin<Write<T>>(
          object({ data, auditId: id, undoable: boolean }),
          path,
          { method, body },
        );
      }
      async function snapshotPage(
        id: number,
        signal?: AbortSignal,
        query?: Pagination,
      ) {
        const validate = object({
          revision: integer,
          snapshot: object({
            ...entry,
            id: (value) => value === id,
            recoverable: boolean,
          }),
          affectedEntries: list(audit),
          reactivatedEntries: list(audit),
          nextOffset: intOrNull,
        });
        return admin<SnapshotPreview>(validate, `/snapshots/${String(id)}`, {
          query,
          signal,
        });
      }
      async function snapshot(
        id: number,
        signal?: AbortSignal,
        query?: Pagination,
      ): Promise<SnapshotPreview> {
        const preview = await snapshotPage(id, signal, query ?? { limit: 100 });
        if (
          query ||
          !preview.snapshot.recoverable ||
          preview.nextOffset === null
        )
          return preview;
        let offset: number | null = preview.nextOffset;
        const affectedEntries = [...preview.affectedEntries];
        const reactivatedEntries = [...preview.reactivatedEntries];
        while (offset !== null) {
          if (
            offset !== affectedEntries.length + reactivatedEntries.length ||
            offset > 100_000
          )
            throw invalidResponse();
          const page = await snapshotPage(id, signal, { limit: 100, offset });
          if (!page.snapshot.recoverable) return page;
          if (page.revision !== preview.revision) {
            throw new ApiError(
              "The rollback impact changed. Open the preview again to review the changes.",
              409,
              "ROLLBACK_IMPACT_CHANGED",
            );
          }
          affectedEntries.push(...page.affectedEntries);
          reactivatedEntries.push(...page.reactivatedEntries);
          if (page.nextOffset !== null && page.nextOffset !== offset + 100)
            throw invalidResponse();
          offset = page.nextOffset;
        }
        return {
          ...preview,
          affectedEntries,
          reactivatedEntries,
          nextOffset: null,
        };
      }
      function simulationSelection(
        mode: SimulationMode,
        seriesId?: number,
      ): SimulationSelection {
        if (mode === "FINISH_SERIES")
          return seriesId === undefined ? { mode } : { mode, seriesId };
        if (seriesId !== undefined)
          throw new ApiError(
            "A series may only be chosen for Finish series.",
            400,
            "INVALID_REQUEST",
          );
        return { mode };
      }
      async function simulatePreview(
        selection: SimulationMode | SimulationSelection,
        signal?: AbortSignal,
        seriesId?: number,
      ) {
        const body =
          typeof selection === "string"
            ? simulationSelection(selection, seriesId)
            : simulationSelection(selection.mode, selection.seriesId);
        return admin<SimulationPreview>(
          validSimulationPreview,
          "/simulate/preview",
          { method: "POST", body, signal },
        );
      }
      return {
        overview: (signal?: AbortSignal) =>
          admin<Overview>(validOverview, "/overview", { signal }),
        simulatePreview,
        async simulate({
          mode,
          seriesId,
          ...confirmation
        }: {
          mode: SimulationMode;
          seriesId?: number;
          planVersion: string;
          confirmed?: boolean;
          confirmation?: string;
        }) {
          return admin<SimulationJob>(job, "/simulate", {
            method: "POST",
            body: { ...simulationSelection(mode, seriesId), ...confirmation },
          });
        },
        job: (id: number, signal?: AbortSignal) =>
          admin<SimulationJob>(job, `/simulate/${String(id)}`, { signal }),
        cancelJob: (id: number) =>
          admin<SimulationJob>(job, `/simulate/${String(id)}/cancel`, {
            method: "POST",
          }),
        playoffs: (signal?: AbortSignal) =>
          admin<{ seasonYear: number; games: Game[] }>(
            object({ seasonYear: integer, games }),
            "/playoffs",
            { signal },
          ),
        revealGames: (gameIds: number[]) =>
          write<{ revealedGameIds: number[] }>(
            object({ revealedGameIds: list(id) }),
            "/playoffs/reveal",
            { gameIds },
          ),
        phase: (body: {
          confirmation: string;
          expectedPhase: Status["phase"];
          expectedSeasonYear: number;
        }) => write<Status>(validStatus, "/phase/advance", body),
        trades: (query?: TradeQuery, signal?: AbortSignal) =>
          admin<{ trades: Trade[]; nextOffset: number | null }>(
            tradePage,
            "/trades",
            { query, signal },
          ),
        trade: (id: number, signal?: AbortSignal) =>
          admin<Trade>(object(trade), `/trades/${String(id)}`, { signal }),
        validateTrade: (body: TradeRequest, signal?: AbortSignal) =>
          admin<TradeValidation>(tradeValidation, "/trades/validate", {
            method: "POST",
            body: tradeBody(body),
            signal,
          }),
        proposeTrade: (body: TradeRequest) =>
          write<Trade>(object(trade), "/trades", tradeBody(body)),
        approveNewTrade: (
          body: TradeRequest,
          overrideReason?: string,
          validationVersion?: string,
        ) =>
          write<Trade & { checklist: TradeAsset[] }>(
            object({ ...trade, checklist: assets }),
            "/trades/approve",
            { ...tradeBody(body), overrideReason, validationVersion },
          ),
        approveTrade: (
          id: number,
          signatures: string[],
          overrideReason?: string,
          validationVersion?: string,
        ) =>
          write<Trade & { checklist: TradeAsset[] }>(
            object({ ...trade, checklist: assets }),
            `/trades/${String(id)}/approve`,
            { signatures, overrideReason, validationVersion },
          ),
        rejectTrade: (id: number, reason: string) =>
          write<Trade>(object(trade), `/trades/${String(id)}/reject`, {
            reason: optionalText(reason),
          }),
        revertTrade: (id: number, reason: string) =>
          write<Trade>(object(trade), `/trades/${String(id)}/revert`, {
            reason,
          }),
        expansion: (signal?: AbortSignal) =>
          admin<Expansion>(expansion, "/expansion", { signal }),
        protections: (
          team: string,
          playerSlugs: string[],
          expectedPlayerSlugs: string[],
        ) =>
          write<Expansion>(
            expansion,
            `/expansion/protections/${key(team)}`,
            { playerSlugs, expectedPlayerSlugs },
            "PUT",
          ),
        lockExpansion: () => write<Expansion>(expansion, "/expansion/lock"),
        coinToss: () => write<Expansion>(expansion, "/expansion/coin-toss"),
        expansionPick: (playerSlug: string, team: string) =>
          write<Expansion>(expansion, "/expansion/picks", { playerSlug, team }),
        undoExpansionPick: (expectedPickId: number) =>
          write<Expansion>(expansion, "/expansion/picks/undo", {
            expectedPickId,
          }),
        draft: (signal?: AbortSignal) =>
          admin<OfficeDraft>(officeDraft, "/draft", { signal }),
        runLottery: (expectedSeasonYear: number) =>
          write<Draft>(draft, "/lottery/run", { expectedSeasonYear }),
        revealLottery: (
          expectedSeasonYear: number,
          expectedRevealedCount: number,
        ) =>
          write<Draft>(draft, "/lottery/reveal", {
            count: 1,
            expectedSeasonYear,
            expectedRevealedCount,
          }),
        draftOrder: (
          expansionPicks: { team: string; round: number; pickNumber: number }[],
        ) => write<Draft>(draft, "/draft/order", { expansionPicks }, "PUT"),
        resolvePick: (id: number, body: PickRuling) =>
          write<Pick>(pick, `/draft/picks/${String(id)}`, body, "PATCH"),
        draftPick: (
          id: number,
          prospectId: number,
          moraleBoost: boolean,
          expectedOwnerTeam: string,
          expectedPickNumber: number,
        ) =>
          write<Draft>(draft, `/draft/picks/${String(id)}/select`, {
            prospectId,
            moraleBoost,
            expectedOwnerTeam,
            expectedPickNumber,
          }),
        undoDraftPick: (expectedSeasonYear: number, expectedAuditId: number) =>
          write<Draft>(draft, "/draft/picks/undo", {
            expectedSeasonYear,
            expectedAuditId,
          }),
        resetDraft: (
          confirmation: string,
          expectedSeasonYear: number,
          expectedAuditIds: number[],
        ) =>
          write<Draft>(draft, "/draft/reset", {
            confirmation,
            expectedSeasonYear,
            expectedAuditIds,
          }),
        freeAgents: (signal?: AbortSignal) =>
          admin<{ seasonYear: number; freeAgents: OfficeFreeAgent[] }>(
            officeAgents,
            "/free-agents",
            { signal },
          ),
        freeAgentCandidates: (signal?: AbortSignal) =>
          admin<{ players: { slug: string; name: string }[] }>(
            object({ players: list(object({ slug: string, name: string })) }),
            "/free-agent-candidates",
            { signal },
          ),
        listFreeAgent: (body: {
          playerSlug: string;
          allowedTeams: string[];
          notes: string;
        }) =>
          write<FreeAgent>(object(freeAgent), "/free-agents", {
            ...body,
            notes: optionalText(body.notes),
          }),
        bid: (
          id: number,
          body: {
            expectedBidRound: number;
            team: string;
            salaryCost: number;
            notes: string;
          },
        ) =>
          write<Bid>(bid, `/free-agents/${String(id)}/bids`, {
            ...body,
            notes: optionalText(body.notes),
          }),
        rejectBid: (id: number, bidId: number, reason: string) =>
          write<Bid>(bid, `/free-agents/${String(id)}/reject`, {
            bidId,
            reason: optionalText(reason),
          }),
        award: (id: number, bidId: number, reason: string) =>
          write<FreeAgent>(
            object(freeAgent),
            `/free-agents/${String(id)}/award`,
            { bidId, reason: optionalText(reason) },
          ),
        closeFreeAgent: (
          id: number,
          reason: string,
          expectedBidRound: number,
        ) =>
          write<FreeAgent>(
            object(freeAgent),
            `/free-agents/${String(id)}/close`,
            { expectedBidRound, reason: optionalText(reason) },
          ),
        release: (slug: string, reason: string, fromTeam: string) =>
          write<FreeAgent>(object(freeAgent), `/players/${key(slug)}/release`, {
            reason,
            fromTeam,
          }),
        rotation: (
          team: string,
          players: Rotation[],
          currentRoster: RosterPlayer[],
        ) =>
          write<RosterPlayer[]>(
            roster,
            `/teams/${key(team)}/rotation`,
            {
              players,
              expected: currentRoster.map(
                ({ slug, rotationOrder, isStarter, targetMinutes }) => ({
                  slug,
                  rotationOrder,
                  isStarter,
                  targetMinutes,
                }),
              ),
            },
            "PUT",
          ),
        correctRoster: (
          team: string,
          body: { playerSlug: string; fromTeam: string; reason: string },
        ) =>
          write<RosterPlayer[]>(
            roster,
            `/teams/${key(team)}/roster`,
            body,
            "PATCH",
          ),
        contract: (slug: string, body: ContractPatch) =>
          write<Contract>(
            contract,
            `/players/${key(slug)}/contract`,
            body,
            "PATCH",
          ),
        tactics: (team: string, body: Tactics, expected: Tactics | null) =>
          write<Tactics>(
            tactics,
            `/teams/${key(team)}/tactics`,
            { ...body, expected },
            "PUT",
          ),
        staff: (
          team: string,
          { role, ...body }: Staff,
          expected: Staff | null,
        ) =>
          write<Staff>(
            staff,
            `/teams/${key(team)}/staff/${key(role)}`,
            { ...body, expected },
            "PUT",
          ),
        settings: (signal?: AbortSignal) =>
          admin<Settings>(settings, "/settings", { signal }),
        async patchSettings(
          body: Partial<Omit<Settings, "seasonYear">> & {
            expectedSeasonYear: number;
            expectedSettings: Partial<Omit<Settings, "seasonYear">>;
            confirmation?: "CAPS";
            reason: string;
          },
        ) {
          const cap =
            body.salaryCap !== undefined ||
            body.maxIndividualSalary !== undefined;
          if (
            !body.reason.trim() ||
            (cap
              ? body.confirmation !== "CAPS"
              : body.rosterMin === undefined && body.rosterMax === undefined)
          ) {
            throw new ApiError(
              "Provide a changed limit, a reason and confirmation for any cap changes.",
              400,
              "INVALID_REQUEST",
            );
          }
          return write<Settings>(settings, "/settings", body, "PATCH");
        },
        popularity: (value: number, reason: string) =>
          write<PopularityChange>(popularityChange, "/popularity", {
            value,
            reason,
          }),
        audit: (query?: TransactionQuery, signal?: AbortSignal) =>
          admin<{
            entries: (Audit & { recoverable: boolean })[];
            latestId: number;
            nextOffset: number | null;
          }>(auditPage, "/audit", { query, signal }),
        snapshot,
        saveSnapshot: (reason: string, actorNote?: string) =>
          write<Audit>(audit, "/snapshots", {
            reason,
            actorNote: optionalText(actorNote),
          }),
        rollback: (
          id: number,
          confirmation: string,
          reason: string,
          revision: number,
          actorNote?: string,
        ) =>
          write<Status>(validStatus, `/snapshots/${String(id)}/rollback`, {
            confirmation,
            reason,
            revision,
            actorNote: optionalText(actorNote),
          }),
        undo: (id: number) =>
          write<Status>(validStatus, `/audit/${String(id)}/undo`),
      };
    },
  };
}

export type PickRuling = {
  reason: string;
  expectedPickNumber: number | null;
  expectedOwnerTeam: string | null;
} & (
  | { expectedStatus: "UNRESOLVED"; status: "AVAILABLE"; ownerTeam: string }
  | { expectedStatus: "UNRESOLVED"; status: "FORFEITED"; ownerTeam?: never }
  | {
      expectedStatus: "AVAILABLE";
      status: "FORFEITED";
      ownerTeam?: never;
      expectedOwnerTeam: string;
    }
);
export type OfficeApi = ReturnType<ReturnType<typeof createClient>["office"]>;
