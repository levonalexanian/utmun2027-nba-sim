import { useMemo } from "react";
import { api } from "../api/client";
import { apiUrl } from "../api/transport";
import type { Conference, Standings } from "../api/types";
import { publicPoll } from "../ui/polling";
import { useQuery } from "../api/use-query";

export function useTeams() {
  return useQuery("/api/teams", (signal) => api.teams(signal));
}

export function useTeamNames() {
  const query = useTeams();
  const names = useMemo(
    () =>
      Object.fromEntries(
        query.data?.map(({ abbreviation, name }) => [abbreviation, name]) ?? [],
      ),
    [query.data],
  );
  return { ...query, names };
}

export function useStandings(season?: number) {
  return useQuery(
    apiUrl("/standings", { season }),
    (signal) => api.standings(signal, { season }),
    publicPoll,
  );
}

export function recordsByTeam(standings?: Standings) {
  return Object.fromEntries(
    standings?.conferences.flatMap(({ teams }) =>
      teams.map((row) => [row.team, row]),
    ) ?? [],
  );
}

const conferences = {
  EAST: "Eastern Conference",
  WEST: "Western Conference",
} satisfies Record<Conference, string>;

export function conferenceLabel(conference: Conference) {
  return conferences[conference];
}

export function parseInteger(value: string | null, min: number, max: number) {
  if (value === null || !/^\d+$/.test(value)) return undefined;
  const number = Number(value);
  return number >= min && number <= max ? number : undefined;
}

export const maxOffset = 100_000;
export const pageSize = 24;

export function withFilters(
  params: URLSearchParams,
  changes: Record<string, string | number | undefined>,
) {
  const next = new URLSearchParams(params);
  for (const [key, value] of Object.entries(changes)) {
    if (value === undefined || value === "") next.delete(key);
    else next.set(key, String(value));
  }
  return next;
}

export function withPageFilter(
  params: URLSearchParams,
  key: string,
  value: string | number,
) {
  return withFilters(params, { offset: undefined, [key]: value || undefined });
}

const resultFilters = { limit: 100 };

export function useLatestResults(interval: number) {
  return useQuery(
    apiUrl("/schedule", resultFilters),
    (signal) => api.schedule(resultFilters, signal),
    interval,
  );
}
