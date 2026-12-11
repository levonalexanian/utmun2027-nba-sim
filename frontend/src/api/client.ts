import { ApiError, httpTransport, type Query, type RequestOptions, type Transport } from "./transport";
import type {
  Audit, Bid, Contract, Draft, Expansion, FreeAgent, Game, GameDetail, Leaders, OfficeFreeAgent, Overview, Pick, PlayerCard,
  PlayerDetail, Playoffs, Popularity, PopularityChange, Rotation, RosterPlayer, Schedule, Settings, SimulationJob,
  SimulationMode, SimulationPreview, Staff, Standings, Status, Tactics, Team, TeamDetail, Trade, TradeAsset,
  TradeRequest, TradeValidation, Transaction, Write,
} from "./types";

const key = encodeURIComponent;

function optionalText(value: string | null | undefined) {
  return value?.trim() || undefined;
}

function tradeBody({ participants, assets, notes }: TradeRequest) {
  return {
    participants,
    assets: assets.map(({ fromTeam, toTeam, playerSlug, pickId }) => ({ fromTeam, toTeam, playerSlug, pickId })),
    notes: optionalText(notes),
  };
}

export function createClient(request: Transport) {
  function get<T>(path: string, query?: Query, signal?: AbortSignal) {
    return request<T>(path, { query, signal });
  }
  return {
    status: (signal?: AbortSignal) => get<Status>("/status", undefined, signal),
    async teams(signal?: AbortSignal) {
      type TeamList = (Team & { wins: number })[];
      const data = await get<TeamList | { teams: TeamList }>("/teams", undefined, signal);
      return Array.isArray(data) ? data : data.teams;
    },
    standings: (signal?: AbortSignal) => get<Standings>("/standings", undefined, signal),
    schedule: (query?: Query, signal?: AbortSignal) => get<Schedule>("/schedule", query, signal),
    game: (id: string, signal?: AbortSignal) => get<GameDetail>(`/games/${key(id)}`, undefined, signal),
    team: (abbr: string, signal?: AbortSignal) => get<TeamDetail>(`/teams/${key(abbr)}`, undefined, signal),
    players: (query?: Query, signal?: AbortSignal) => get<{ players: PlayerCard[]; nextOffset: number | null }>("/players", query, signal),
    player: (slug: string, signal?: AbortSignal) => get<PlayerDetail>(`/players/${key(slug)}`, undefined, signal),
    leaders: (query?: Query, signal?: AbortSignal) => get<Leaders>("/leaders", query, signal),
    playoffs: (signal?: AbortSignal) => get<Playoffs>("/playoffs", undefined, signal),
    draft: (signal?: AbortSignal) => get<Draft>("/draft", undefined, signal),
    freeAgents: (signal?: AbortSignal) => get<{ seasonYear: number; freeAgents: FreeAgent[] }>("/free-agents", undefined, signal),
    transactions: (query?: Query, signal?: AbortSignal) => get<{ seasonYear: number; transactions: Transaction[]; nextOffset: number | null }>("/transactions", query, signal),
    popularity: (signal?: AbortSignal) => get<Popularity>("/popularity", undefined, signal),
    office(token: string, unauthorized?: () => void) {
      async function admin<T>(path: string, options: RequestOptions = {}) {
        try {
          return await request<T>(`/admin${path}`, { ...options, token });
        } catch (error) {
          if (error instanceof ApiError && error.status === 401) unauthorized?.();
          throw error;
        }
      }
      function write<T>(path: string, body?: object, method: RequestOptions["method"] = "POST") {
        return admin<Write<T>>(path, { method, body });
      }
      return {
        overview: (signal?: AbortSignal) => admin<Overview>("/overview", { signal }),
        simulatePreview: (mode: SimulationMode, signal?: AbortSignal, seriesId?: number) => admin<SimulationPreview>("/simulate/preview", { method: "POST", body: { mode, seriesId }, signal }),
        simulate: (body: { mode: SimulationMode; seriesId?: number; confirmed?: boolean; confirmation?: string }) => admin<SimulationJob>("/simulate", { method: "POST", body }),
        job: (id: number, signal?: AbortSignal) => admin<SimulationJob>(`/simulate/${id}`, { signal }),
        cancelJob: (id: number) => admin<SimulationJob>(`/simulate/${id}/cancel`, { method: "POST" }),
        playoffs: (signal?: AbortSignal) => admin<{ seasonYear: number; games: Game[] }>("/playoffs", { signal }),
        revealGames: (gameIds: number[]) => write<{ revealedGameIds: number[] }>("/playoffs/reveal", { gameIds }),
        phase: (body: { confirmation: string; expectedPhase: Status["phase"] }) => write<Status>("/phase/advance", body),
        trades: (query?: Query, signal?: AbortSignal) => admin<{ trades: Trade[]; nextOffset: number | null }>("/trades", { query, signal }),
        trade: (id: number, signal?: AbortSignal) => admin<Trade>(`/trades/${id}`, { signal }),
        validateTrade: (body: TradeRequest, signal?: AbortSignal) => admin<TradeValidation>("/trades/validate", { method: "POST", body: tradeBody(body), signal }),
        proposeTrade: (body: TradeRequest) => write<Trade>("/trades", tradeBody(body)),
        approveNewTrade: (body: TradeRequest, overrideReason?: string) =>
          write<Trade & { checklist: TradeAsset[] }>("/trades/approve", { ...tradeBody(body), overrideReason }),
        approveTrade: (id: number, signatures: string[], overrideReason?: string) => write<Trade & { checklist: TradeAsset[] }>(`/trades/${id}/approve`, { signatures, overrideReason }),
        rejectTrade: (id: number, reason: string) => write<Trade>(`/trades/${id}/reject`, { reason: optionalText(reason) }),
        revertTrade: (id: number, reason: string) => write<Trade>(`/trades/${id}/revert`, { reason }),
        expansion: (signal?: AbortSignal) => admin<Expansion>("/expansion", { signal }),
        protections: (team: string, playerSlugs: string[]) => write<Expansion>(`/expansion/protections/${key(team)}`, { playerSlugs }, "PUT"),
        lockExpansion: () => write<Expansion>("/expansion/lock"),
        coinToss: () => write<Expansion>("/expansion/coin-toss"),
        expansionPick: (playerSlug: string, team: string) => write<Expansion>("/expansion/picks", { playerSlug, team }),
        undoExpansionPick: () => write<Expansion>("/expansion/picks/undo"),
        draft: (signal?: AbortSignal) => admin<Draft>("/draft", { signal }),
        runLottery: () => write<Draft>("/lottery/run"),
        revealLottery: () => write<Draft>("/lottery/reveal", { count: 1 }),
        draftOrder: (expansionPicks: { team: string; round: number; pickNumber: number }[]) => write<Draft>("/draft/order", { expansionPicks }, "PUT"),
        resolvePick: (id: number, body: { status: string; ownerTeam: string | null; reason: string }) => write<Pick>(`/draft/picks/${id}`, body, "PATCH"),
        draftPick: (id: number, prospectId: number, moraleBoost: boolean) => write<Draft>(`/draft/picks/${id}/select`, { prospectId, moraleBoost }),
        undoDraftPick: () => write<Draft>("/draft/picks/undo"),
        resetDraft: (confirmation: string) => write<Draft>("/draft/reset", { confirmation }),
        freeAgents: (signal?: AbortSignal) => admin<{ seasonYear: number; freeAgents: OfficeFreeAgent[] }>("/free-agents", { signal }),
        listFreeAgent: (body: { playerSlug: string; allowedTeams: string[]; notes: string }) => write<FreeAgent>("/free-agents", { ...body, notes: optionalText(body.notes) }),
        bid: (id: number, body: { team: string; salaryCost: number; notes: string }) => write<Bid>(`/free-agents/${id}/bids`, { ...body, notes: optionalText(body.notes) }),
        award: (id: number, bidId: number, reason: string) => write<FreeAgent>(`/free-agents/${id}/award`, { bidId, reason: optionalText(reason) }),
        closeFreeAgent: (id: number, reason: string) => write<FreeAgent>(`/free-agents/${id}/close`, { reason: optionalText(reason) }),
        release: (slug: string, reason: string) => write<FreeAgent>(`/players/${key(slug)}/release`, { reason }),
        rotation: (team: string, players: Rotation[]) => write<RosterPlayer[]>(`/teams/${key(team)}/rotation`, { players }, "PUT"),
        correctRoster: (team: string, body: { playerSlug: string; fromTeam: string; reason: string }) =>
          write<RosterPlayer[]>(`/teams/${key(team)}/roster`, body, "PATCH"),
        contract: (slug: string, body: PickContract) => write<Contract>(`/players/${key(slug)}/contract`, body, "PATCH"),
        tactics: (team: string, body: Tactics) => write<Tactics>(`/teams/${key(team)}/tactics`, body, "PUT"),
        staff: (team: string, { role, ...body }: Staff) => write<Staff>(`/teams/${key(team)}/staff/${key(role)}`, body, "PUT"),
        settings: (signal?: AbortSignal) => admin<Settings>("/settings", { signal }),
        patchSettings: (body: Partial<Omit<Settings, "seasonYear">> & { confirmation?: string; reason?: string }) => write<Settings>("/settings", body, "PATCH"),
        popularity: (value: number, reason: string) => write<PopularityChange>("/popularity", { value, reason }),
        audit: (query?: Query, signal?: AbortSignal) => admin<{ entries: Audit[]; nextOffset: number | null }>("/audit", { query, signal }),
        snapshot: (id: number, signal?: AbortSignal) => admin<{ snapshot: Audit; affectedEntries: Audit[] }>(`/snapshots/${id}`, { signal }),
        saveSnapshot: (reason: string) => write<Audit>("/snapshots", { reason }),
        rollback: (id: number, confirmation: string, reason: string) => write<Status>(`/snapshots/${id}/rollback`, { confirmation, reason }),
        undo: (id: number) => write<Status>(`/audit/${id}/undo`),
      };
    },
  };
}

type PickContract = Omit<Contract, "startSeasonYear"> & { reason: string };
export type OfficeApi = ReturnType<ReturnType<typeof createClient>["office"]>;

const useMock = import.meta.env.VITE_API_MODE === "mock" || (import.meta.env.MODE === "test" && import.meta.env.VITE_API_MODE !== "http");
const transport = useMock ? (await import("./mock")).mockTransport : httpTransport();
export const api = createClient(transport);
export const fixtureMode = useMock;
