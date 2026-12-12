import type { ComponentProps, ReactNode, SubmitEvent } from "react";
import { TeamSelect } from "../public/components";
import { useTeamNames } from "../public/data";
import { ErrorPanel } from "../ui/ui";

export function submitAsync(
  handler: (event: SubmitEvent<HTMLFormElement>) => Promise<void>,
) {
  return (event: SubmitEvent<HTMLFormElement>) => {
    void handler(event);
  };
}

export function TeamOptions({
  teams,
  children,
}: {
  teams: ReturnType<typeof useTeamNames>;
  children: ReactNode;
}) {
  return (
    <>
      {!teams.error && !teams.data && (
        <p role="status" className="text-muted">
          Loading teams…
        </p>
      )}
      {teams.error && <ErrorPanel error={teams.error} retry={teams.retry} />}
      {teams.data && !teams.error && children}
    </>
  );
}

export function OfficeTeamSelect({
  filter,
  ...props
}: Omit<ComponentProps<typeof TeamSelect>, "names"> & {
  filter?: (team: string) => boolean;
}) {
  const teams = useTeamNames();
  const names = filter
    ? Object.fromEntries(
        Object.entries(teams.names).filter(([team]) => filter(team)),
      )
    : teams.names;
  return (
    <TeamOptions teams={teams}>
      <TeamSelect {...props} names={names} />
    </TeamOptions>
  );
}

export { foldSlug as searchText } from "../ui/player-search";

export function sentence(value: string) {
  return value.endsWith(".") ? value : value + ".";
}
