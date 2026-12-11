import type { ComponentProps, ReactNode } from "react";
import { TeamSelect } from "../public/components";
import { useTeams } from "../public/competition";
import { ErrorPanel } from "../ui/ui";

export function TeamOptions({ teams, children }: { teams: ReturnType<typeof useTeams>; children: ReactNode }) {
  return <>
    {teams.loading && !teams.data && <p role="status" className="text-muted">Loading teams…</p>}
    {teams.error && <ErrorPanel error={teams.error} retry={teams.retry} />}
    {teams.data && !teams.error && children}
  </>;
}

export function OfficeTeamSelect({ filter, ...props }: Omit<ComponentProps<typeof TeamSelect>, "names"> & { filter?: (team: string) => boolean }) {
  const teams = useTeams();
  const names = filter ? Object.fromEntries(Object.entries(teams.names).filter(([team]) => filter(team))) : teams.names;
  return <TeamOptions teams={teams}><TeamSelect {...props} names={names} /></TeamOptions>;
}

export function searchText(value: string) {
  return value.normalize("NFD").replace(/\p{Diacritic}/gu, "").trim().toLowerCase();
}

export function sentence(value: string) {
  return value.endsWith(".") ? value : value + ".";
}
