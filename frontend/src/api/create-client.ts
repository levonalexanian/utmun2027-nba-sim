import { ApiError, invalidResponse, isRecord, type Query, type RequestOptions, type Transport } from "./transport";
import { gameStages, phaseOrder, playerPools, positions } from "./types";
import type {
  Audit, AuditKind, Bid, Contract, ContractPatch, FreeAgentList, LeaderStat, Draft, Expansion, FreeAgent, Game, GameDetail, Leaders, OfficeDraft, OfficeFreeAgent, Overview, Pick, PlayerCard,
  PlayerDetail, Playoffs, Popularity, PopularityChange, Rotation, RosterPlayer, Schedule, Settings, SimulationJob,
  SimulationMode, SimulationPreview, SimulationSelection, SnapshotPreview, Staff, Standings, Status, Tactics, Team, TeamDetail, Trade, TradeAsset,
  TradeRequest, TradeValidation, Transaction, Write,
} from "./types";

const key = encodeURIComponent;

type Pagination = { limit?: number; offset?: number };
type SeasonalPage = Pagination & { season?: number };
type ScheduleQuery = SeasonalPage & { day?: number; team?: string; stage?: Game["stage"] };
type PlayerQuery = Pagination & { q?: string; team?: string; position?: typeof positions[number]; pool?: typeof playerPools[number] };
type LeaderQuery = { stat?: LeaderStat; season?: number; limit?: number };
type TransactionQuery = Pagination & { team?: string; kind?: AuditKind | "" };
type TradeQuery = Pagination & { status?: Trade["status"] | "" };

function optionalText(value: string | null | undefined) {
  return value?.trim() || undefined;
}

export function tradeBody({ participants, assets, notes }: TradeRequest) {
  return {
    participants,
    assets: assets.map(({ fromTeam, toTeam, playerSlug, pickId }) => ({ fromTeam, toTeam, playerSlug, pickId })),
    notes: optionalText(notes),
  };
}

function nullableInteger(value: unknown) {
  return value === null || Number.isSafeInteger(value);
}

function validStatus(value: unknown): value is Status {
  return isRecord(value) && Number.isSafeInteger(value.seasonYear) && Number.isSafeInteger(value.simDay)
    && Number.isSafeInteger(value.popularity) && typeof value.tradeDeadlinePassed === "boolean"
    && phaseOrder.some((phase) => value.phase === phase);
}

function validSchedule(value: unknown): value is Schedule {
  return isRecord(value) && Number.isSafeInteger(value.seasonYear) && nullableInteger(value.day)
    && nullableInteger(value.nextOffset) && Array.isArray(value.games)
    && value.games.every((game: unknown) => isRecord(game)
      && Number.isSafeInteger(game.id) && Number.isSafeInteger(game.seasonYear) && Number.isSafeInteger(game.day)
      && (gameStages.some((stage) => stage === game.stage))
      && (game.status === "SCHEDULED" || game.status === "FINAL")
      && typeof game.homeTeam === "string" && typeof game.awayTeam === "string"
      && nullableInteger(game.homeScore) && nullableInteger(game.awayScore)
      && typeof game.revealed === "boolean" && Number.isSafeInteger(game.overtimePeriods)
      && (game.playInSlot === null || typeof game.playInSlot === "string")
      && nullableInteger(game.seriesId) && nullableInteger(game.seriesGameNumber));
}

function validWrite(value: unknown): value is Write<unknown> {
  return isRecord(value) && typeof value.data === "object" && value.data !== null
    && Number.isSafeInteger(value.auditId) && typeof value.undoable === "boolean";
}

function checked<T>(value: T, valid: (value: unknown) => boolean): T {
  if (!valid(value)) throw invalidResponse();
  return value;
}

export function createClient(transport: Transport) {
  async function request<T>(path: string, options: RequestOptions) {
    if (options.signal) return transport<T>(path, options);
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(new DOMException("The request timed out.", "TimeoutError")), 30_000);
    try {
      return await Promise.race([
        transport<T>(path, { ...options, signal: controller.signal }),
        new Promise<never>((_, reject) => controller.signal.addEventListener("abort", () => reject(controller.signal.reason))),
      ]);
    } finally {
      clearTimeout(timer);
    }
  }

  function get<T>(path: string, query?: Query, signal?: AbortSignal) {
    return request<T>(path, { query, signal });
  }
  return {
    status: async (signal?: AbortSignal) => checked(await get<Status>("/status", undefined, signal), validStatus),
    async teams(signal?: AbortSignal) {
      type TeamList = (Team & { wins: number })[];
      const response = await get<{ teams: TeamList }>("/teams", undefined, signal);
      return checked(response, (value) => isRecord(value) && Array.isArray(value.teams)).teams;
    },
    standings: (signal?: AbortSignal, query?: { season?: number }) => get<Standings>("/standings", query, signal),
    schedule: async (query?: ScheduleQuery, signal?: AbortSignal) => checked(await get<Schedule>("/schedule", query, signal), validSchedule),
    game: (id: string, signal?: AbortSignal) => get<GameDetail>(`/games/${key(id)}`, undefined, signal),
    team: (abbr: string, signal?: AbortSignal) => get<TeamDetail>(`/teams/${key(abbr)}`, undefined, signal),
    players: (query?: PlayerQuery, signal?: AbortSignal) => get<{ players: PlayerCard[]; nextOffset: number | null }>("/players", query, signal),
    player: (slug: string, signal?: AbortSignal) => get<PlayerDetail>(`/players/${key(slug)}`, undefined, signal),
    leaders: (query?: LeaderQuery, signal?: AbortSignal) => get<Leaders>("/leaders", query, signal),
    playoffs: (signal?: AbortSignal) => get<Playoffs>("/playoffs", undefined, signal),
    draft: (signal?: AbortSignal) => get<Draft>("/draft", undefined, signal),
    freeAgents: (signal?: AbortSignal) => get<FreeAgentList>("/free-agents", undefined, signal),
    transactions: (query?: TransactionQuery & { season?: number }, signal?: AbortSignal) => get<{ seasonYear: number; transactions: Transaction[]; nextOffset: number | null }>("/transactions", query, signal),
    popularity: (signal?: AbortSignal, query?: SeasonalPage) => get<Popularity>("/popularity", query, signal),
    office(token: string, unauthorized?: () => void, session?: AbortSignal) {
      async function admin<T>(path: string, options: RequestOptions = {}) {
        session?.throwIfAborted();
        const signal = session && options.signal ? AbortSignal.any([session, options.signal]) : session ?? options.signal;
        try {
          const response = await request<T>(`/admin${path}`, { ...options, signal, token });
          signal?.throwIfAborted();
          return response;
        } catch (error) {
          options.signal?.throwIfAborted();
          if (error instanceof ApiError && error.status === 401) unauthorized?.();
          throw error;
        }
      }
      async function write<T>(path: string, body?: object, method: RequestOptions["method"] = "POST") {
        return checked(await admin<Write<T>>(path, { method, body }), validWrite);
      }
      async function snapshotPage(id: number, signal?: AbortSignal, query?: Pagination) {
        return checked(await admin<SnapshotPreview>(`/snapshots/${id}`, { query, signal }), (value) =>
          isRecord(value) && Number.isSafeInteger(value.revision) && isRecord(value.snapshot) && value.snapshot.id === id && typeof value.snapshot.recoverable === "boolean"
          && Array.isArray(value.affectedEntries) && Array.isArray(value.reactivatedEntries) && nullableInteger(value.nextOffset));
      }
      async function snapshot(id: number, signal?: AbortSignal, query?: Pagination): Promise<SnapshotPreview> {
        const preview = await snapshotPage(id, signal, query);
        if (query || !preview.snapshot.recoverable || preview.nextOffset === null) return preview;
        let offset: number | null = preview.nextOffset;
        const affectedEntries = [...preview.affectedEntries];
        const reactivatedEntries = [...preview.reactivatedEntries];
        while (offset !== null) {
          const page = await snapshotPage(id, signal, { limit: 100, offset });
          if (!page.snapshot.recoverable) return page;
          if (page.revision !== preview.revision) {
            throw new ApiError("The rollback impact changed. Open the preview again to review the changes.", 409, "ROLLBACK_IMPACT_CHANGED");
          }
          affectedEntries.push(...page.affectedEntries);
          reactivatedEntries.push(...page.reactivatedEntries);
          if (page.nextOffset !== null && page.nextOffset <= offset) throw invalidResponse();
          offset = page.nextOffset;
        }
        return { ...preview, affectedEntries, reactivatedEntries, nextOffset: null };
      }
      function simulationSelection(mode: SimulationMode, seriesId?: number): SimulationSelection {
        if (mode === "FINISH_SERIES") return { mode, seriesId };
        if (seriesId !== undefined) throw new ApiError("A series may only be chosen for Finish series.", 400, "INVALID_REQUEST");
        return { mode };
      }
      async function simulatePreview(selection: SimulationMode | SimulationSelection, signal?: AbortSignal, seriesId?: number) {
        const body = typeof selection === "string"
          ? simulationSelection(selection, seriesId)
          : simulationSelection(selection.mode, selection.seriesId);
        return admin<SimulationPreview>("/simulate/preview", { method: "POST", body, signal });
      }
      return {
        overview: (signal?: AbortSignal) => admin<Overview>("/overview", { signal }),
        simulatePreview,
        async simulate({ mode, seriesId, ...confirmation }: { mode: SimulationMode; seriesId?: number; planVersion: string; confirmed?: boolean; confirmation?: string }) {
          return admin<SimulationJob>("/simulate", { method: "POST", body: { ...simulationSelection(mode, seriesId), ...confirmation } });
        },
        job: (id: number, signal?: AbortSignal) => admin<SimulationJob>(`/simulate/${id}`, { signal }),
        cancelJob: (id: number) => admin<SimulationJob>(`/simulate/${id}/cancel`, { method: "POST" }),
        playoffs: (signal?: AbortSignal) => admin<{ seasonYear: number; games: Game[] }>("/playoffs", { signal }),
        revealGames: (gameIds: number[]) => write<{ revealedGameIds: number[] }>("/playoffs/reveal", { gameIds }),
        phase: (body: { confirmation: string; expectedPhase: Status["phase"]; expectedSeasonYear: number }) => write<Status>("/phase/advance", body),
        trades: (query?: TradeQuery, signal?: AbortSignal) => admin<{ trades: Trade[]; nextOffset: number | null }>("/trades", { query, signal }),
        trade: (id: number, signal?: AbortSignal) => admin<Trade>(`/trades/${id}`, { signal }),
        validateTrade: (body: TradeRequest, signal?: AbortSignal) => admin<TradeValidation>("/trades/validate", { method: "POST", body: tradeBody(body), signal }),
        proposeTrade: (body: TradeRequest) => write<Trade>("/trades", tradeBody(body)),
        approveNewTrade: (body: TradeRequest, overrideReason?: string, validationVersion?: string) =>
          write<Trade & { checklist: TradeAsset[] }>("/trades/approve", { ...tradeBody(body), overrideReason, validationVersion }),
        approveTrade: (id: number, signatures: string[], overrideReason?: string, validationVersion?: string) => write<Trade & { checklist: TradeAsset[] }>(`/trades/${id}/approve`, { signatures, overrideReason, validationVersion }),
        rejectTrade: (id: number, reason: string) => write<Trade>(`/trades/${id}/reject`, { reason: optionalText(reason) }),
        revertTrade: (id: number, reason: string) => write<Trade>(`/trades/${id}/revert`, { reason }),
        expansion: (signal?: AbortSignal) => admin<Expansion>("/expansion", { signal }),
        protections: (team: string, playerSlugs: string[], expectedPlayerSlugs: string[]) => write<Expansion>(`/expansion/protections/${key(team)}`, { playerSlugs, expectedPlayerSlugs }, "PUT"),
        lockExpansion: () => write<Expansion>("/expansion/lock"),
        coinToss: () => write<Expansion>("/expansion/coin-toss"),
        expansionPick: (playerSlug: string, team: string) => write<Expansion>("/expansion/picks", { playerSlug, team }),
        undoExpansionPick: (expectedPickId: number) => write<Expansion>("/expansion/picks/undo", { expectedPickId }),
        draft: (signal?: AbortSignal) => admin<OfficeDraft>("/draft", { signal }),
        runLottery: (expectedSeasonYear: number) => write<Draft>("/lottery/run", { expectedSeasonYear }),
        revealLottery: (expectedSeasonYear: number, expectedRevealedCount: number) => write<Draft>("/lottery/reveal", { count: 1, expectedSeasonYear, expectedRevealedCount }),
        draftOrder: (expansionPicks: { team: string; round: number; pickNumber: number }[]) => write<Draft>("/draft/order", { expansionPicks }, "PUT"),
        resolvePick: (id: number, body: PickRuling) => write<Pick>(`/draft/picks/${id}`, body, "PATCH"),
        draftPick: (id: number, prospectId: number, moraleBoost: boolean, expectedOwnerTeam: string, expectedPickNumber: number) =>
          write<Draft>(`/draft/picks/${id}/select`, { prospectId, moraleBoost, expectedOwnerTeam, expectedPickNumber }),
        undoDraftPick: (expectedSeasonYear: number, expectedAuditId: number) =>
          write<Draft>("/draft/picks/undo", { expectedSeasonYear, expectedAuditId }),
        resetDraft: (confirmation: string, expectedSeasonYear: number, expectedAuditIds: number[]) =>
          write<Draft>("/draft/reset", { confirmation, expectedSeasonYear, expectedAuditIds }),
        freeAgents: (signal?: AbortSignal) => admin<{ seasonYear: number; freeAgents: OfficeFreeAgent[] }>("/free-agents", { signal }),
        freeAgentCandidates: (signal?: AbortSignal) => admin<{ players: { slug: string; name: string }[] }>("/free-agent-candidates", { signal }),
        listFreeAgent: (body: { playerSlug: string; allowedTeams: string[]; notes: string }) => write<FreeAgent>("/free-agents", { ...body, notes: optionalText(body.notes) }),
        bid: (id: number, body: { expectedBidRound: number; team: string; salaryCost: number; notes: string }) => write<Bid>(`/free-agents/${id}/bids`, { ...body, notes: optionalText(body.notes) }),
        rejectBid: (id: number, bidId: number, reason: string) => write<Bid>(`/free-agents/${id}/reject`, { bidId, reason: optionalText(reason) }),
        award: (id: number, bidId: number, reason: string) => write<FreeAgent>(`/free-agents/${id}/award`, { bidId, reason: optionalText(reason) }),
        closeFreeAgent: (id: number, reason: string, expectedBidRound: number) => write<FreeAgent>(`/free-agents/${id}/close`, { expectedBidRound, reason: optionalText(reason) }),
        release: (slug: string, reason: string, fromTeam: string) => write<FreeAgent>(`/players/${key(slug)}/release`, { reason, fromTeam }),
        rotation: (team: string, players: Rotation[], roster: RosterPlayer[]) => write<RosterPlayer[]>(`/teams/${key(team)}/rotation`, { players, expected: roster.map(({ slug, rotationOrder, isStarter, targetMinutes }) => ({ slug, rotationOrder, isStarter, targetMinutes })) }, "PUT"),
        correctRoster: (team: string, body: { playerSlug: string; fromTeam: string; reason: string }) =>
          write<RosterPlayer[]>(`/teams/${key(team)}/roster`, body, "PATCH"),
        contract: (slug: string, body: ContractPatch) => write<Contract>(`/players/${key(slug)}/contract`, body, "PATCH"),
        tactics: (team: string, body: Tactics, expected: Tactics | null) => write<Tactics>(`/teams/${key(team)}/tactics`, { ...body, expected }, "PUT"),
        staff: (team: string, { role, ...body }: Staff, expected: Staff | null) => write<Staff>(`/teams/${key(team)}/staff/${key(role)}`, { ...body, expected }, "PUT"),
        settings: (signal?: AbortSignal) => admin<Settings>("/settings", { signal }),
        async patchSettings(body: Partial<Omit<Settings, "seasonYear">> & { expectedSeasonYear: number; expectedSettings: Partial<Omit<Settings, "seasonYear">>; confirmation?: "CAPS"; reason: string }) {
          const cap = body.salaryCap !== undefined || body.maxIndividualSalary !== undefined;
          if (!body.reason.trim() || (cap ? body.confirmation !== "CAPS" : body.rosterMin === undefined && body.rosterMax === undefined)) {
            throw new ApiError("Provide a changed limit, a reason and confirmation for any cap changes.", 400, "INVALID_REQUEST");
          }
          return write<Settings>("/settings", body, "PATCH");
        },
        popularity: (value: number, reason: string) => write<PopularityChange>("/popularity", { value, reason }),
        audit: (query?: TransactionQuery, signal?: AbortSignal) => admin<{ entries: (Audit & { recoverable: boolean })[]; latestId: number; nextOffset: number | null }>("/audit", { query, signal }),
        snapshot,
        saveSnapshot: (reason: string, actorNote?: string) => write<Audit>("/snapshots", { reason, actorNote: optionalText(actorNote) }),
        rollback: (id: number, confirmation: string, reason: string, revision: number, actorNote?: string) => write<Status>(`/snapshots/${id}/rollback`, { confirmation, reason, revision, actorNote: optionalText(actorNote) }),
        undo: (id: number) => write<Status>(`/audit/${id}/undo`),
      };
    },
  };
}

export type PickRuling = { reason: string; expectedPickNumber: number | null; expectedOwnerTeam: string | null } & (
  | { expectedStatus: "UNRESOLVED"; status: "AVAILABLE"; ownerTeam: string }
  | { expectedStatus: "UNRESOLVED"; status: "FORFEITED"; ownerTeam?: never }
  | { expectedStatus: "AVAILABLE"; status: "FORFEITED"; ownerTeam?: never; expectedOwnerTeam: string }
);
export type OfficeApi = ReturnType<ReturnType<typeof createClient>["office"]>;
