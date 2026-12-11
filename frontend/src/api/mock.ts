import { ApiError, apiUrl, type Query, type RequestOptions, type Transport } from "./transport";
import type { Draft, Leaders, PlayerCard, Schedule, Status, Transaction } from "./types";
import regular from "./fixtures/regular.json";
import draft from "./fixtures/draft.json";
import clock from "./fixtures/on-the-clock.json";
import playoffs from "./fixtures/playoffs.json";

const phases: Record<string, Record<string, unknown>> = { draft, "on-the-clock": clock, playoffs };
const recording: Record<string, unknown> = { ...regular, ...phases[import.meta.env.VITE_FIXTURE_PHASE ?? ""] };
const status = recording["/status"] as Status;

function page<T>(items: T[], query: Query, defaultLimit: number) {
  const offset = Number(query.offset ?? 0);
  const limit = Number(query.limit ?? defaultLimit);
  return { items: items.slice(offset, offset + limit), nextOffset: offset + limit < items.length ? offset + limit : null };
}

function searchName(value: string) {
  return value.normalize("NFD").replace(/\p{Mark}/gu, "").toLowerCase();
}

function read(path: string, query: Query) {
  switch (path) {
    case "/schedule": {
      const day = query.day === undefined ? status.simDay || null : Number(query.day);
      const schedule = recording[apiUrl(path, { day: day ?? undefined }).slice(4)] as Schedule | undefined;
      const games = schedule?.games.filter((game) => (!query.team || [game.homeTeam, game.awayTeam].includes(String(query.team))) &&
        (!query.stage || game.stage === query.stage)) ?? [];
      const { items, nextOffset } = page(games, query, 30);
      return { day, seasonYear: status.seasonYear, games: items, nextOffset };
    }
    case "/players": {
      const { players } = regular["/players"] as { players: PlayerCard[] };
      const name = searchName(String(query.q ?? ""));
      const matches = players.filter((player) => searchName(player.name).includes(name) &&
        (!query.team || player.team === query.team) && (!query.position || [player.position, player.secondaryPosition].includes(String(query.position))) &&
        (!query.pool || query.pool === "ROSTER" && player.team || query.pool === "FREE_AGENT" && player.freeAgent || query.pool === "PROSPECT" && player.prospect));
      const { items, nextOffset } = page(matches, query, 24);
      return { players: items, nextOffset };
    }
    case "/leaders": {
      const recorded = recording[apiUrl(path, { limit: 20, stat: query.stat ?? "PTS" }).slice(4)] as Leaders;
      return { ...recorded, leaders: recorded.leaders.slice(0, Number(query.limit ?? 20)) };
    }
    case "/transactions": {
      const { transactions } = regular["/transactions"] as { transactions: Transaction[] };
      const matches = transactions.filter((entry) => (!query.team || entry.teams.includes(String(query.team))) &&
        (!query.kind || entry.kind === query.kind));
      const { items, nextOffset } = page(matches, query, 30);
      return { seasonYear: status.seasonYear, transactions: items, nextOffset };
    }
    case "/draft": return recording[path] as Draft;
    default: return recording[path];
  }
}

export const mockTransport: Transport = async <T>(path: string, options?: RequestOptions): Promise<T> => {
  options?.signal?.throwIfAborted();
  const data = read(path, options?.query ?? {});
  if (data === undefined) throw new ApiError("This page is outside the recorded demo.", 404, "NOT_FOUND");
  return structuredClone(data) as T;
};
