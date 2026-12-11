import { useState } from "react";
import { api } from "../api/client";
import type { Expansion, PlayerCard } from "../api/types";
import { useTeams } from "../public/competition";
import { QueryView } from "../ui/query-view";
import { Empty, ErrorPanel, PageTitle, Panel, TeamChip } from "../ui/ui";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";

function ProtectionForm({ team, draft }: { team: string; draft: Expansion }) {
  const action = useOfficeAction("expansion", "teams", "draft", "trade-validation");
  const roster = useOfficeQuery(`protect:${team}`, (signal) => api.team(team, signal), 0, "teams");
  const saved = draft.protections.find((entry) => entry.team === team)?.playerSlugs ?? [];
  const [edited, setEdited] = useState<string[]>();
  const selected = edited ?? saved;
  return <QueryView query={roster} rows={5}>{({ roster }) => <>
    <p className="eyebrow">Protected players · {selected.length}/8</p>
    <ul className="office-scroll-list divide-y divide-line">
      {roster.map((player) => <li key={player.slug}><label className="flex min-h-11 items-center gap-2">
        <input type="checkbox" className="accent-accent" checked={selected.includes(player.slug)}
          disabled={draft.protectionsLockedAt !== null || (selected.length >= 8 && !selected.includes(player.slug))}
          onChange={(event) => setEdited(event.target.checked ? [...selected, player.slug] : selected.filter((slug) => slug !== player.slug))} />
        <span>{player.name}</span>
      </label></li>)}
    </ul>
    {action.error && <ErrorPanel error={action.error} />}
    {!draft.protectionsLockedAt && <button type="button" className="action primary" disabled={selected.length !== 8 || action.busy || !edited} onClick={async () => {
      if (await action.run(() => action.api.protections(team, selected), `${team} protections saved.`)) setEdited(undefined);
    }}>Save protected eight</button>}
  </>}</QueryView>;
}

function ExpansionBoard({ draft }: { draft: Expansion }) {
  const action = useOfficeAction("expansion", "teams", "draft", "trade-validation");
  const teams = useTeams();
  const [selectedTeam, setSelectedTeam] = useState("");
  const [search, setSearch] = useState("");
  const existing = teams.data?.filter((team) => !team.isExpansion) ?? [];
  const losingTeams = new Set(draft.picks.map((pick) => pick.fromTeam));
  const current = draft.onTheClock;
  const pool = draft.available.filter((player) => !losingTeams.has(player.team ?? "") &&
    `${player.name} ${player.team}`.toLowerCase().includes(search.trim().toLowerCase()));
  function select(player: PlayerCard) {
    if (!current) return;
    void action.run(() => action.api.expansionPick(player.slug, current), `${current} selected ${player.name}.`, {
      title: `${current} selects ${player.name}?`, detail: `${player.team} cannot lose another player in the expansion draft.`, label: "Confirm pick",
    });
  }
  return <>
    <div className="panel panel-pad cluster">
      <span className={`badge ${current ? "current" : ""}`}>{draft.completedAt ? "Draft complete" : current ? `${current} on the clock` : "Awaiting coin toss"}</span>
      {!draft.protectionsLockedAt && <button type="button" className="action" disabled={action.busy} onClick={() => void action.run(
        action.api.lockExpansion, "Protections locked.", { title: "Lock all protected players?", detail: "The server checks the protected eight and the available pool for each existing team.", label: "Lock protections" },
      )}>Lock protections</button>}
      {!draft.firstTeam && <button type="button" className="action primary" disabled={action.busy || !draft.protectionsLockedAt}
        onClick={() => void action.run(action.api.coinToss, "First selection decided.", { title: "Run the expansion coin toss?", label: "Toss coin" })}>Toss coin</button>}
      {!!draft.picks.length && <button type="button" className="action" disabled={action.busy} onClick={() => void action.run(
        action.api.undoExpansionPick, "Expansion pick undone.", { title: "Undo the most recent expansion selection?", label: "Undo pick" },
      )}>Undo last pick</button>}
    </div>
    {action.error && <ErrorPanel error={action.error} />}
    <div className="expansion-layout">
      <Panel title="Protections">
        <div className="panel-pad grid gap-3">
          <label className="form-label">Existing team<select className="field" value={selectedTeam} onChange={(event) => setSelectedTeam(event.target.value)}>
            <option value="">Choose team</option>{existing.map((team) => <option key={team.id} value={team.abbreviation}>
              {team.abbreviation} · {draft.protections.find((entry) => entry.team === team.abbreviation)?.playerSlugs.length ?? 0}/8
            </option>)}
          </select></label>
          {selectedTeam ? <ProtectionForm key={selectedTeam} team={selectedTeam} draft={draft} /> : <p className="text-muted">Review each team’s protected eight.</p>}
        </div>
      </Panel>
      <Panel title="Available pool">
        <div className="panel-pad grid gap-3">
          <input className="field" type="search" data-office-search aria-label="Search available players" value={search} onChange={(event) => setSearch(event.target.value)} placeholder="Search name or team" />
          {pool.length ? <div className="office-scroll-list divide-y divide-line">{pool.map((player) => <button type="button" className="pool-player" key={player.slug}
            disabled={!current || action.busy} onClick={() => select(player)}>
            <TeamChip abbr={player.team} size={20} /><span>{player.name}</span><span className="ml-auto text-muted">{player.salaryCost} cost</span>
          </button>)}</div> : <Empty>{search ? "No eligible players match your search." : "The pool fills as teams submit their protections."}</Empty>}
          {losingTeams.size > 0 && <details><summary className="min-h-11 py-2 text-muted">{losingTeams.size} teams have lost a player</summary>
            <div className="cluster">{[...losingTeams].map((abbr) => <TeamChip key={abbr} abbr={abbr} size={20} />)}</div>
          </details>}
        </div>
      </Panel>
      <div className="expansion-picks">{["SEA", "LVJ"].map((abbr) => <Panel title={abbr} key={abbr} className={current === abbr ? "border-accent" : ""}>
        <ol className="divide-y divide-line">{Array.from({ length: 12 }, (_, index) => {
          const pick = draft.picks.filter((pick) => pick.toTeam === abbr)[index];
          return <li key={index} className="flex min-h-9 items-center gap-2 px-2 py-1 text-xs"><span className="text-muted">{index + 1}</span>
            {pick ? (pick.playerName ?? "Player selected") : "–"}</li>;
        })}</ol>
      </Panel>)}</div>
    </div>
  </>;
}

export function ExpansionPage() {
  const { api } = useOffice();
  const query = useOfficeQuery("expansion", api.expansion, 0, "expansion");
  return <>
    <PageTitle title="Expansion draft" detail="Protected rosters and the 24 alternating Seattle and Las Vegas selections." />
    <QueryView query={query}>{(draft) => <ExpansionBoard draft={draft} />}</QueryView>
  </>;
}
