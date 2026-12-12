import { useOverview } from "./office-shell";
import { useState } from "react";
import { api } from "../api/client";
import { ApiError } from "../api/transport";
import type { Expansion, PlayerCard } from "../api/types";
import { useTeams } from "../public/competition";
import { OfficeQueryView } from "./query-view";
import { Empty, ErrorPanel, PageTitle, Panel, TeamChip } from "../ui/ui";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";
import { TeamOptions, searchText, sentence } from "./fields";

function ProtectionForm({ team, saved }: { team: string; saved: string[] }) {
  const action = useOfficeAction("expansion", "teams", "draft", "trade-validation");
  const roster = useOfficeQuery(`protect:${team}`, (signal) => api.team(team, signal), 0, "teams");
  const [edited, setEdited] = useState<string[]>();
  const selected = edited ?? saved;
  return <OfficeQueryView query={roster} rows={5}>{({ roster }) => <>
    <p className="eyebrow">Protected players · {selected.length}/8</p>
    <ul className="office-scroll-list divide-y divide-line">
      {roster.map((player) => <li key={player.slug}><label className="flex min-h-11 items-center gap-2">
        <input type="checkbox" className="accent-accent" checked={selected.includes(player.slug)}
          disabled={action.busy || (selected.length >= 8 && !selected.includes(player.slug))}
          onChange={(event) => setEdited(event.target.checked ? [...selected, player.slug] : selected.filter((slug) => slug !== player.slug))} />
        <span>{player.name}</span>
      </label></li>)}
    </ul>
    {action.error && <ErrorPanel error={action.error} />}
    <button type="button" className="action primary" disabled={selected.length !== 8 || action.busy || selected.every((slug, index) => slug === saved[index])} onClick={async () => {
      if (await action.run(() => action.api.protections(team, selected), `${team} protections saved.`)) setEdited(undefined);
    }}>Save protected eight</button>
  </>}</OfficeQueryView>;
}

function LockedProtections({ team, slugs }: { team: string; slugs: string[] }) {
  const query = useOfficeQuery(`locked-protections:${team}:${slugs.join(",")}`, (signal) => Promise.all(slugs.map(async (slug) => {
    try {
      return (await api.player(slug, signal)).player.name;
    } catch (cause) {
      if (cause instanceof ApiError && cause.status === 404) return slug;
      throw cause;
    }
  })));
  return <OfficeQueryView query={query}>{(names) => <>
    <p className="eyebrow">Protected players · {names.length}/8</p>
    <ul className="office-scroll-list divide-y divide-line">
      {names.map((name, index) => <li key={slugs[index]}><label className="flex min-h-11 items-center gap-2">
        <input type="checkbox" className="accent-accent" checked disabled /><span>{name}</span>
      </label></li>)}
    </ul>
  </>}</OfficeQueryView>;
}

function ExpansionBoard({ draft, active, selectedTeam, setSelectedTeam, search, setSearch }: {
  draft: Expansion; active: boolean; selectedTeam: string; setSelectedTeam: (team: string) => void;
  search: string; setSearch: (search: string) => void;
}) {
  const action = useOfficeAction("expansion", "teams", "draft", "trade-validation");
  const teams = useTeams();
  const existing = teams.data?.filter((team) => !team.isExpansion) ?? [];
  const losingTeams = new Set(draft.picks.map((pick) => pick.fromTeam));
  const current = draft.onTheClock;
  const query = searchText(search);
  const pool = draft.available.filter((player) =>
    searchText(`${player.name} ${player.team ?? ""}`).includes(query) ||
    searchText(player.slug.replaceAll("-", " ")).includes(query));
  const protections = new Map(draft.protections.map(({ team, playerSlugs }) => [team, playerSlugs]));
  const picks = { SEA: [], LVJ: [] } as Record<string, Expansion["picks"]>;
  for (const pick of draft.picks) picks[pick.toTeam]?.push(pick);
  const incomplete = existing.filter(({ abbreviation }) => protections.get(abbreviation)?.length !== 8).map(({ abbreviation }) => abbreviation);
  const details = action.error instanceof ApiError ? action.error.details : null;
  const invalid = details && typeof details === "object" && "teams" in details && Array.isArray(details.teams) ?
    details.teams.filter((team): team is string => typeof team === "string") : [];
  const status = draft.completedAt ? "Draft complete" : current ? `${current} on the clock` :
    draft.protectionsLockedAt ? "Awaiting coin toss" : "Recording protections";
  function select(player: PlayerCard) {
    if (!active || !current) return;
    void action.run(() => action.api.expansionPick(player.slug, current), sentence(`${current} selected ${player.name}`), {
      title: `${current} selects ${player.name}?`, detail: `${player.team} cannot lose another player in the expansion draft.`, label: "Confirm pick",
    });
  }
  return <>
    <div className="panel panel-pad cluster">
      <span className={`badge ${current ? "current" : ""}`}>{status}</span>
      {active && !draft.protectionsLockedAt && <button type="button" className="action" disabled={action.busy || !teams.data || Boolean(teams.error) || incomplete.length > 0} onClick={() => void action.run(
        action.api.lockExpansion, "Protections locked.", { title: "Lock all protected players?", detail: "The server checks the protected eight and the available pool for each existing team.", label: "Lock protections" },
      )}>Lock protections</button>}
      {active && !draft.firstTeam && <button type="button" className="action primary" disabled={action.busy || !draft.protectionsLockedAt}
        onClick={() => void action.run(action.api.coinToss, "First selection decided.", { title: "Run the expansion coin toss?", label: "Toss coin" })}>Toss coin</button>}
      {active && !!draft.picks.length && <button type="button" className="action" disabled={action.busy} onClick={() => void action.run(
        () => action.api.undoExpansionPick(draft.picks.at(-1)!.id), "Expansion pick undone.", { title: "Undo the most recent expansion selection?", label: "Undo pick" },
      )}>Undo last pick</button>}
    </div>
    {action.error && <ErrorPanel error={action.error} />}
    {active && !draft.protectionsLockedAt && !!incomplete.length && <p className="text-muted">{incomplete.length} teams still need to save eight protections.</p>}
    {!!invalid.length && <div className="cluster" aria-label="Teams that need protection changes">{invalid.map((team) =>
      <button key={team} type="button" className="action" onClick={() => setSelectedTeam(team)}>Review {team} protections</button>)}</div>}
    <div className="expansion-layout">
      <Panel title="Protections">
        <div className="panel-pad grid gap-3">
          <TeamOptions teams={teams}><label className="form-label">Existing team<select className="field" value={selectedTeam} onChange={(event) => setSelectedTeam(event.target.value)}>
            <option value="">Choose team</option>{existing.map((team) => <option key={team.id} value={team.abbreviation}>
              {team.abbreviation} · {protections.get(team.abbreviation)?.length ?? 0}/8
            </option>)}
          </select></label></TeamOptions>
          {selectedTeam ? active && !draft.protectionsLockedAt ?
            <ProtectionForm key={selectedTeam} team={selectedTeam} saved={protections.get(selectedTeam) ?? []} /> :
            <LockedProtections key={selectedTeam} team={selectedTeam} slugs={protections.get(selectedTeam) ?? []} /> : <p className="text-muted">Review each team’s protected eight.</p>}
        </div>
      </Panel>
      <Panel title="Available pool">
        <div className="panel-pad grid gap-3">
          <input className="field" type="search" data-office-search aria-label="Search available players" value={search} onChange={(event) => setSearch(event.target.value)} placeholder="Search name or team" />
          {pool.length ? <div className="office-scroll-list divide-y divide-line">{pool.map((player) => <button type="button" className="pool-player" key={player.slug}
            disabled={!active || !current || action.busy} onClick={() => select(player)}>
            <TeamChip abbr={player.team} size={20} /><span>{player.name}</span><span className="ml-auto text-muted">{player.salaryCost} cost</span>
          </button>)}</div> : <Empty>{draft.completedAt ? "All expansion selections are complete." : search ? "No eligible players match your search." : "The pool fills as teams submit their protections."}</Empty>}
          {losingTeams.size > 0 && <details><summary className="min-h-11 py-2 text-muted">{losingTeams.size} teams have lost a player</summary>
            <div className="cluster">{[...losingTeams].map((abbr) => <TeamChip key={abbr} abbr={abbr} size={20} />)}</div>
          </details>}
        </div>
      </Panel>
      <div className="expansion-picks">{["SEA", "LVJ"].map((abbr) => <Panel title={abbr} key={abbr} className={current === abbr ? "border-accent" : ""}>
        <ol className="divide-y divide-line">{Array.from({ length: 12 }, (_, index) => {
          const pick = picks[abbr]?.[index];
          return <li key={index} className="flex min-h-9 items-center gap-2 px-2 py-1 text-xs"><span className="text-muted">{index + 1}</span>
            {pick ? (pick.playerName ?? "Player selected") : "–"}</li>;
        })}</ol>
      </Panel>)}</div>
    </div>
  </>;
}

export function ExpansionPage() {
  const { api } = useOffice();
  const [selectedTeam, setSelectedTeam] = useState("");
  const [search, setSearch] = useState("");
  const query = useOfficeQuery("expansion", api.expansion, 5000, "expansion");
  const overview = useOverview();
  return <>
    <PageTitle title="Expansion draft" detail="Protected rosters and the 24 alternating Seattle and Las Vegas selections." />
    <OfficeQueryView query={overview}>{({ status }) => <OfficeQueryView query={query}>{(draft) =>
      <fieldset className="stack min-w-0" disabled={query.refreshing || overview.refreshing || Boolean(query.error || overview.error)}>
        <ExpansionBoard draft={draft} active={status.phase === "EXPANSION_DRAFT" && status.seasonYear === draft.seasonYear}
          selectedTeam={selectedTeam} setSelectedTeam={setSelectedTeam} search={search} setSearch={setSearch} />
      </fieldset>}</OfficeQueryView>}</OfficeQueryView>
  </>;
}
