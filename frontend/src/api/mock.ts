import { foldSlug } from "../ui/player-search";
import {
  ApiError,
  invalidResponse,
  queryParams,
  type Query,
  type RequestOptions,
  type Transport,
} from "./transport";
import {
  leaderStats,
  gameStages,
  positions,
  playerPools,
  type FreeAgentList,
  type Draft,
  type Game,
  type GameDetail,
  type LeaderStat,
  type Leaders,
  type PlayerCard,
  type PlayerDetail,
  type Playoffs,
  type Popularity,
  type Schedule,
  type Standings,
  type Status,
  type Team,
  type TeamDetail,
  type Transaction,
} from "./types";
import regularData from "./fixtures/regular.json";
import draftData from "./fixtures/draft.json";
import playoffsData from "./fixtures/playoffs.json";

interface Recording {
  status: Status;
  teams: { teams: (Team & { wins: number })[] };
  standings?: Standings;
  draft?: Draft;
  playoffs?: Playoffs;
  popularity?: Popularity;
  freeAgents?: FreeAgentList;
  schedule?: Record<string, Schedule>;
  gameDetails?: Record<string, GameDetail>;
  leaders?: Partial<Record<LeaderStat, Leaders>>;
  players?: PlayerCard[];
  playerProfiles?: Record<string, PlayerDetail>;
  teamProfiles?: Record<string, TeamDetail>;
  transactions?: Transaction[];
}

type DraftRecording = Required<
  Pick<Recording, "status" | "teams" | "draft">
> & {
  player: PlayerDetail;
  firstPick: {
    selection: Draft["picks"][number];
    onTheClock: number | null;
    player: PlayerDetail;
  };
};

function hydrateRecording(value: unknown): unknown {
  // The opening recordings predate salary breakdowns and contain no contract amendments.
  function hydrate(item: unknown) {
    if (!item || typeof item !== "object") return;
    if (
      "slug" in item &&
      "salaryCost" in item &&
      "team" in item &&
      !("openingSalaryCost" in item)
    ) {
      Object.assign(item, {
        openingSalaryCost: item.salaryCost,
        activeSalaryCost: item.team ? item.salaryCost : null,
      });
    } else {
      Object.values(item).forEach(hydrate);
    }
  }
  hydrate(value);
  return value;
}

const regular = hydrateRecording(regularData) as Recording;
for (const pick of regular.draft?.picks ?? []) {
  const rookie = regular.players?.find(({ slug }) => slug === pick.playerSlug);
  if (rookie) rookie.draftYear = pick.year;
}
const playoffs = playoffsData as Recording;
const opening = hydrateRecording(draftData) as DraftRecording;
const { selection, onTheClock, player } = opening.firstPick;
const draft = {
  status: opening.status,
  teams: opening.teams,
  draft: opening.draft,
  playerProfiles: { [opening.player.player.slug]: opening.player },
};
const clock = {
  ...draft,
  draft: {
    ...opening.draft,
    picks: opening.draft.picks.map((pick) =>
      pick.id === selection.id ? selection : pick,
    ),
    onTheClock,
    prospects: opening.draft.prospects.filter(
      ({ player }) => player.slug !== selection.playerSlug,
    ),
  },
  playerProfiles: {
    [player.player.slug]: {
      ...player,
      bio: { ...player.bio, draftPickNumber: selection.pickNumber },
    },
  },
};
const phases = {
  regular,
  draft,
  "on-the-clock": clock,
  playoffs,
} satisfies Record<string, Recording>;
export type FixturePhase = keyof typeof phases;

function unavailable(): never {
  throw new ApiError(
    "This view is outside the recorded demo.",
    404,
    "NOT_FOUND",
  );
}

function invalid(field: string, message: string): never {
  throw new ApiError(message, 400, "INVALID_REQUEST", { field });
}

function integer(query: Query, key: string, min: number, max: number) {
  const value = query[key];
  if (value === undefined) return undefined;
  if (!/^\d+$/.test(String(value)) || !Number.isSafeInteger(Number(value)))
    invalid(key, key + " must be an integer.");
  const number = Number(value);
  if (number < min || number > max)
    invalid(key, `${key} must be between ${String(min)} and ${String(max)}.`);
  return number;
}

function page<T>(items: T[], query: Query) {
  const offset = integer(query, "offset", 0, 100_000) ?? 0;
  const limit = integer(query, "limit", 1, 100) ?? 50;
  return {
    items: items.slice(offset, offset + limit),
    nextOffset: offset + limit < items.length ? offset + limit : null,
  };
}

function readSchedule(games: Game[], query: Query, seasonYear: number) {
  const filtered = games.filter(
    (game) =>
      (!query.team ||
        [game.homeTeam, game.awayTeam].includes(String(query.team))) &&
      (!query.stage || game.stage === query.stage),
  );
  const day =
    integer(query, "day", 1, 10_000) ??
    (query.team
      ? null
      : (filtered.filter(({ revealed }) => revealed).at(-1)?.day ??
        filtered[0]?.day ??
        null));
  const { items, nextOffset } = page(
    day === null ? filtered : filtered.filter((game) => game.day === day),
    query,
  );
  return { day, seasonYear, games: items, nextOffset } satisfies Schedule;
}

function readPlayers(players: PlayerCard[], query: Query) {
  const name = String(query.q ?? "").trim();
  const slug = foldSlug(name);
  const matches = players.filter(
    (player) =>
      (!name ||
        player.name.toLowerCase().includes(name.toLowerCase()) ||
        (slug !== "" &&
          (player.slug.includes(slug) ||
            foldSlug(player.name).includes(slug)))) &&
      (!query.team || player.team === query.team) &&
      (!query.position ||
        [player.position, player.secondaryPosition].includes(
          String(query.position),
        )) &&
      (!query.pool ||
        (query.pool === "ROSTER" && Boolean(player.team)) ||
        (query.pool === "FREE_AGENT" && player.freeAgent) ||
        (query.pool === "PROSPECT" && player.prospect)),
  );
  const { items, nextOffset } = page(matches, query);
  return { players: items, nextOffset };
}

const kinds = [
  "TRADE_APPROVED",
  "TRADE_PENDING",
  "TRADE_REJECTED",
  "TRADE_REVERTED",
  "FREE_AGENT_SIGNED",
  "FREE_AGENT_LISTED",
  "FREE_AGENT_BID",
  "FREE_AGENT_CLOSED",
  "PLAYER_RELEASED",
  "DRAFT_SELECTION",
  "DRAFT_PICK_RESOLVED",
  "DRAFT_PICK_PASSED",
  "DRAFT_RESET",
  "EXPANSION_SELECTION",
  "ROSTER_EDIT",
  "CONTRACT_EDIT",
  "TACTICS_EDIT",
  "STAFF_EDIT",
  "SETTINGS_EDIT",
  "PHASE_CHANGE",
  "POSTSEASON_REVEAL",
  "SNAPSHOT_CREATED",
  "SIM_RUN",
  "INJURY_EDIT",
  "POPULARITY_EDIT",
  "DRAFT_LOTTERY",
  "ROLLBACK",
];
const filters: Record<string, string[]> = {
  "/status": [],
  "/teams": [],
  "/standings": ["season"],
  "/draft": ["season", "year"],
  "/playoffs": ["season"],
  "/free-agents": ["season"],
  "/leaders": ["season", "stat", "limit"],
  "/players": ["q", "team", "position", "pool", "limit", "offset"],
  "/schedule": ["season", "stage", "team", "day", "limit", "offset"],
  "/transactions": ["season", "team", "kind", "limit", "offset"],
  "/popularity": ["season", "limit", "offset"],
};

function checkQuery(path: string, query: Query, recording: Recording) {
  const allowed =
    filters[path] ?? (/^\/players\/[^/]+$/.test(path) ? ["season"] : []);
  for (const key of Object.keys(query))
    if (!allowed.includes(key)) invalid(key, "Unknown query parameter.");
  if (query.year !== undefined && query.season !== undefined)
    invalid("season", "Supply only one draft season.");
  const year = integer(
    query,
    query.year === undefined ? "season" : "year",
    2026,
    9999,
  );
  if (year !== undefined && year !== recording.status.seasonYear) unavailable();
  function check(field: string, choices: readonly string[]) {
    if (query[field] !== undefined && !choices.includes(String(query[field])))
      invalid(field, field + " has an invalid value.");
  }
  check("stage", gameStages);
  check("position", positions);
  check("pool", playerPools);
  check("kind", kinds);
  if (query.q !== undefined) {
    const name = String(query.q).trim();
    if (
      !name ||
      new TextEncoder().encode(name).length > 80 ||
      name.includes("\0")
    )
      invalid("q", "q must be between 1 and 80 bytes.");
  }
  if (query.team !== undefined) {
    if (!/^[A-Z]{2,3}$/.test(String(query.team)))
      invalid("team", "A team must be an uppercase abbreviation.");
    if (
      !recording.teams.teams.some(
        ({ abbreviation }) => abbreviation === query.team,
      )
    )
      unavailable();
  }
}

export function createFixtureTransport(phase: keyof typeof phases): Transport {
  if (!Object.hasOwn(phases, phase))
    throw new Error("Unrecognized fixture phase: " + phase);
  const recording: Recording = phases[phase];
  const games =
    recording.schedule &&
    Object.values(recording.schedule)
      .flatMap(({ games }) => games)
      .sort((left, right) => left.day - right.day || left.id - right.id);

  function read(path: string, query: Query) {
    const seasonYear = recording.status.seasonYear;
    checkQuery(path, query, recording);
    switch (path) {
      case "/status":
        return recording.status;
      case "/teams":
        return recording.teams;
      case "/standings":
        return recording.standings;
      case "/draft":
        return recording.draft;
      case "/playoffs":
        return recording.playoffs;
      case "/free-agents":
        return recording.freeAgents;
      case "/schedule":
        return games && readSchedule(games, query, seasonYear);
      case "/players":
        return recording.players && readPlayers(recording.players, query);
      case "/leaders": {
        const stat = query.stat ?? "PTS";
        if (!leaderStats.some((key) => key === stat))
          invalid("stat", "stat has an invalid value.");
        const limit = integer(query, "limit", 1, 100) ?? 20;
        const leaders = recording.leaders?.[stat as LeaderStat];
        return (
          leaders && { ...leaders, leaders: leaders.leaders.slice(0, limit) }
        );
      }
      case "/transactions": {
        if (!recording.transactions) return undefined;
        const matches = recording.transactions.filter(
          (entry) =>
            (!query.team || entry.teams.includes(String(query.team))) &&
            (!query.kind || entry.kind === query.kind),
        );
        const { items, nextOffset } = page(matches, query);
        return { seasonYear, transactions: items, nextOffset };
      }
      case "/popularity": {
        if (!recording.popularity) return undefined;
        const { value, history } = recording.popularity;
        const { items, nextOffset } = page([...history].reverse(), query);
        return {
          value,
          history: items.reverse(),
          nextOffset,
        } satisfies Popularity;
      }
      default: {
        const match = /^\/(teams|players|games)\/([^/]+)$/.exec(path);
        if (!match) return undefined;
        const [, resource, id] = match;
        if (!id) return undefined;
        const decoded = decodeURIComponent(id);
        if (resource === "teams") {
          if (!/^[A-Z]{2,3}$/.test(decoded))
            invalid("team", "A team must be an uppercase abbreviation.");
          return recording.teamProfiles?.[decoded];
        }
        if (resource === "players") {
          if (!/^[a-zA-Z0-9_-]{1,80}$/.test(decoded))
            invalid("player slug", "Invalid player slug.");
          if (Object.hasOwn(recording.playerProfiles ?? {}, decoded))
            return recording.playerProfiles?.[decoded];
          return undefined;
        }
        const number = integer(
          { id: decoded },
          "id",
          1,
          Number.MAX_SAFE_INTEGER,
        );
        return number === undefined
          ? undefined
          : recording.gameDetails?.[number];
      }
    }
  }

  return async <T>(path: string, options: RequestOptions = {}): Promise<T> => {
    await Promise.resolve();
    options.signal?.throwIfAborted();
    if (
      (options.method ?? "GET") !== "GET" ||
      options.token !== undefined ||
      options.body !== undefined ||
      path.startsWith("/admin/")
    ) {
      throw new ApiError(
        "The recorded demo only supports public reads.",
        405,
        "FIXTURE_READ_ONLY",
      );
    }
    const result = read(path, Object.fromEntries(queryParams(options.query)));
    if (result !== undefined && options.validate && !options.validate(result))
      throw invalidResponse();
    return result === undefined
      ? unavailable()
      : (structuredClone(result) as T);
  };
}

let activeFixture: Transport | undefined;
export const mockTransport: Transport = (path, options) => {
  if (!activeFixture) {
    const configured: unknown = import.meta.env.VITE_FIXTURE_PHASE;
    const phase =
      configured === undefined || configured === "" ? "regular" : configured;
    if (!isFixturePhase(phase)) throw new Error("Unrecognized fixture phase.");
    activeFixture = createFixtureTransport(phase);
  }
  return activeFixture(path, options);
};

function isFixturePhase(phase: unknown): phase is FixturePhase {
  return typeof phase === "string" && Object.hasOwn(phases, phase);
}
