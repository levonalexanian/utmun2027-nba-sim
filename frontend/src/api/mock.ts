import { ApiError, type Query, type RequestOptions, type Transport } from "./transport";
import { leaderStats, type Draft, type Game, type GameDetail, type LeaderStat, type Leaders, type PlayerCard,
  type PlayerDetail, type Playoffs, type Popularity, type Schedule, type Standings, type Status, type Team,
  type TeamDetail, type Transaction,
} from "./types";
import regularData from "./fixtures/regular.json";
import draftData from "./fixtures/draft.json";
import playoffsData from "./fixtures/playoffs.json";

type Recording = {
  status: Status;
  teams: { teams: (Team & { wins: number })[] };
  standings?: Standings;
  draft?: Draft;
  playoffs?: Playoffs;
  popularity?: Popularity;
  freeAgents?: unknown;
  schedule?: Record<string, Schedule>;
  gameDetails?: Record<string, GameDetail>;
  leaders?: Partial<Record<LeaderStat, Leaders>>;
  players?: PlayerCard[];
  playerProfiles?: Record<string, PlayerDetail>;
  teamProfiles?: Record<string, TeamDetail>;
  transactions?: Transaction[];
};

type DraftRecording = Required<Pick<Recording, "status" | "teams" | "draft">> & {
  player: PlayerDetail;
  firstPick: { selection: Draft["picks"][number]; onTheClock: number | null; player: PlayerDetail };
};

function recording<T>(value: unknown): T {
  // The opening recordings predate salary breakdowns and contain no contract amendments.
  function hydrate(item: unknown) {
    if (!item || typeof item !== "object") return;
    if ("slug" in item && "salaryCost" in item && "team" in item && !("openingSalaryCost" in item)) {
      Object.assign(item, { openingSalaryCost: item.salaryCost, activeSalaryCost: item.team ? item.salaryCost : null });
    } else {
      Object.values(item).forEach(hydrate);
    }
  }
  hydrate(value);
  return value as T;
}

const regular = recording<Recording>(regularData);
const playoffs = playoffsData as Recording;
const opening = recording<DraftRecording>(draftData);
const { selection, onTheClock, player } = opening.firstPick;
const draft = {
  status: opening.status, teams: opening.teams, draft: opening.draft,
  playerProfiles: { [opening.player.player.slug]: opening.player },
};
const clock = {
  ...draft,
  draft: {
    ...opening.draft,
    picks: opening.draft.picks.map((pick) => pick.id === selection.id ? selection : pick),
    onTheClock,
    prospects: opening.draft.prospects.filter(({ player }) => player.slug !== selection.playerSlug),
  },
  playerProfiles: { [player.player.slug]: player },
};
const phases = { regular, draft, "on-the-clock": clock, playoffs } satisfies Record<string, Recording>;

function unavailable(): never {
  throw new ApiError("This view is outside the recorded demo.", 404, "NOT_FOUND");
}

function invalid(field: string, message: string): never {
  throw new ApiError(message, 400, "INVALID_REQUEST", { field });
}

function integer(query: Query, key: string, min: number, max: number) {
  const value = query[key];
  if (value === undefined) return undefined;
  if (!/^\d+$/.test(String(value)) || !Number.isSafeInteger(Number(value))) invalid(key, key + " must be an integer.");
  const number = Number(value);
  if (number < min || number > max) invalid(key, `${key} must be between ${min} and ${max}.`);
  return number;
}

function page<T>(items: T[], query: Query) {
  const offset = integer(query, "offset", 0, 100_000) ?? 0;
  const limit = integer(query, "limit", 1, 100) ?? 50;
  return { items: items.slice(offset, offset + limit), nextOffset: offset + limit < items.length ? offset + limit : null };
}

const transliterations: Record<string, string> = { đ: "d", ø: "o", ł: "l", ß: "ss", ı: "i", æ: "ae", œ: "oe" };
function foldSlug(value: string) {
  return value.normalize("NFKD").toLowerCase().replace(/[đøłßıæœ]/g, (letter) => transliterations[letter]!)
    .replace(/[.'’\p{Mark}]/gu, "").replace(/[^a-z\d]+/g, "-").replace(/^-|-$/g, "");
}

function readSchedule(games: Game[], query: Query, seasonYear: number) {
  const filtered = games.filter((game) => (!query.team || [game.homeTeam, game.awayTeam].includes(String(query.team))) &&
    (!query.stage || game.stage === query.stage));
  const day = integer(query, "day", 1, 10_000)
    ?? (query.team ? null : filtered.filter(({ revealed }) => revealed).at(-1)?.day ?? filtered[0]?.day ?? null);
  const { items, nextOffset } = page(day === null ? filtered : filtered.filter((game) => game.day === day), query);
  return { day, seasonYear, games: items, nextOffset } satisfies Schedule;
}

function readPlayers(players: PlayerCard[], query: Query) {
  const name = String(query.q ?? "").trim();
  const slug = foldSlug(name);
  const matches = players.filter((player) =>
    (!name || player.name.toLowerCase().includes(name.toLowerCase()) || slug !== "" && (player.slug.includes(slug) || foldSlug(player.name).includes(slug))) &&
    (!query.team || player.team === query.team) &&
    (!query.position || [player.position, player.secondaryPosition].includes(String(query.position))) &&
    (!query.pool || query.pool === "ROSTER" && player.team || query.pool === "FREE_AGENT" && player.freeAgent || query.pool === "PROSPECT" && player.prospect));
  const { items, nextOffset } = page(matches, query);
  return { players: items, nextOffset };
}

export function createFixtureTransport(phase: keyof typeof phases = "regular"): Transport {
  if (!Object.hasOwn(phases, phase)) throw new Error("Unrecognized fixture phase: " + phase);
  const recording: Recording = phases[phase];
  const games = recording.schedule && Object.values(recording.schedule).flatMap(({ games }) => games)
    .sort((left, right) => left.day - right.day || left.id - right.id);

  function read(path: string, query: Query) {
    const seasonYear = recording.status.seasonYear;
    if (query.season !== undefined && query.season !== seasonYear) unavailable();
    switch (path) {
      case "/status": return recording.status;
      case "/teams": return recording.teams;
      case "/standings": return recording.standings;
      case "/draft": return recording.draft;
      case "/playoffs": return recording.playoffs;
      case "/free-agents": return recording.freeAgents;
      case "/schedule": return games && readSchedule(games, query, seasonYear);
      case "/players": return recording.players && readPlayers(recording.players, query);
      case "/leaders": {
        const stat = query.stat ?? "PTS";
        if (!leaderStats.some((key) => key === stat)) invalid("stat", "stat has an invalid value.");
        const limit = integer(query, "limit", 1, 100) ?? 20;
        const leaders = recording.leaders?.[stat as LeaderStat];
        return leaders && { ...leaders, leaders: leaders.leaders.slice(0, limit) };
      }
      case "/transactions": {
        if (!recording.transactions) return undefined;
        const matches = recording.transactions.filter((entry) => (!query.team || entry.teams.includes(String(query.team))) &&
          (!query.kind || entry.kind === query.kind));
        const { items, nextOffset } = page(matches, query);
        return { seasonYear, transactions: items, nextOffset };
      }
      case "/popularity": {
        if (!recording.popularity) return undefined;
        const { value, history } = recording.popularity;
        const { items, nextOffset } = page([...history].reverse(), query);
        return { value, history: items.reverse(), nextOffset } satisfies Popularity;
      }
      default: {
        const [, resource, id] = path.split("/");
        if (!id) return undefined;
        const decoded = decodeURIComponent(id);
        if (resource === "teams" && Object.hasOwn(recording.teamProfiles ?? {}, decoded)) return recording.teamProfiles?.[decoded];
        if (resource === "players" && Object.hasOwn(recording.playerProfiles ?? {}, decoded)) return recording.playerProfiles?.[decoded];
        if (resource === "games" && Object.hasOwn(recording.gameDetails ?? {}, decoded)) return recording.gameDetails?.[decoded];
        return undefined;
      }
    }
  }

  return async <T>(path: string, options: RequestOptions = {}): Promise<T> => {
    options.signal?.throwIfAborted();
    if ((options.method ?? "GET") !== "GET" || options.token !== undefined || options.body !== undefined || path.startsWith("/admin/")) {
      throw new ApiError("The recorded demo only supports public reads.", 405, "FIXTURE_READ_ONLY");
    }
    const result = read(path, options.query ?? {});
    return result === undefined ? unavailable() : structuredClone(result) as T;
  };
}

let activeFixture: Transport | undefined;
export const mockTransport: Transport = (path, options) => {
  activeFixture ??= createFixtureTransport(import.meta.env.VITE_FIXTURE_PHASE || "regular");
  return activeFixture(path, options);
};
