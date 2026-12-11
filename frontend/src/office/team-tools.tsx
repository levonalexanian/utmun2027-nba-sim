import { useState, type FormEvent } from "react";
import { api } from "../api/client";
import type { Rotation, Staff, Tactics, TeamDetail } from "../api/types";
import { useTeams } from "../public/competition";
import { CapMeter, TeamSelect } from "../public/components";
import { words } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { Empty, ErrorPanel, PageTitle, Panel } from "../ui/ui";
import { useOfficeAction, useOfficeQuery } from "./context";

function TeamTool({ title, children }: { title: string; children: (team: TeamDetail) => React.ReactNode }) {
  const { names } = useTeams();
  const [team, setTeam] = useState("");
  const query = useOfficeQuery(`office-team:${team}`, (signal) => team ? api.team(team, signal) : Promise.resolve(null), 0, "teams");
  return <>
    <PageTitle title={title} actions={<TeamSelect names={names} value={team} onChange={setTeam} all="Choose a team" />} />
    <QueryView query={query}>{(data) => data ? children(data) : <Panel><Empty>Select a team to edit its {title.toLowerCase()}.</Empty></Panel>}</QueryView>
  </>;
}

function RosterEditor({ team, cap, roster }: TeamDetail) {
  const action = useOfficeAction("teams", "contracts", "free-agency", "trade-validation");
  const [edits, setEdits] = useState<Record<string, Partial<Rotation>>>({});
  const [selected, setSelected] = useState("");
  const active = roster.find((item) => item.slug === selected);
  const changes = roster.map((player) => ({
    playerSlug: player.slug, rotationOrder: player.rotationOrder, isStarter: player.isStarter,
    targetMinutes: player.targetMinutes, ...edits[player.slug],
  }));
  function update(slug: string, values: Partial<Rotation>) {
    setEdits((old) => ({ ...old, [slug]: { ...old[slug], ...values } }));
  }
  async function save(event: FormEvent) {
    event.preventDefault();
    if (await action.run(() => action.api.rotation(team.abbreviation, changes), "Rotation saved.", { title: "Save rotation?", label: "Save rotation" })) setEdits({});
  }
  return <>
    <Panel title={team.name}><div className="panel-pad"><CapMeter cap={cap} abbr={team.abbreviation} /></div></Panel>
    {action.error && <ErrorPanel error={action.error} />}
    <Panel title="Rotation">{roster.length > 0 ? <form onSubmit={save}>
      <div className="table-scroll" tabIndex={0} role="region" aria-label="Roster rotation">
        <table className="stats-table"><caption className="sr-only">Edit roster rotation</caption>
          <thead><tr><th scope="col" className="pinned">Player</th><th scope="col">Position</th><th scope="col">Order</th><th scope="col">Starter</th><th scope="col">Target minutes</th></tr></thead>
          <tbody>{roster.map((player, index) => <tr key={player.slug}>
            <th scope="row" className="pinned">{player.name}</th><td>{player.position}</td>
            <td><input className="field rotation-field max-w-20" type="number" min="1" max={cap.rosterMax} value={changes[index]?.rotationOrder ?? ""}
              aria-label={`${player.name} rotation order`} onChange={(event) => update(player.slug, { rotationOrder: event.target.value ? event.target.valueAsNumber : null })} /></td>
            <td><label className="rotation-starter flex w-11 items-center justify-center"><input type="checkbox" className="accent-accent" checked={changes[index]?.isStarter ?? false} aria-label={`${player.name} starter`}
              onChange={(event) => update(player.slug, { isStarter: event.target.checked })} /></label></td>
            <td><input className="field rotation-field max-w-24" type="number" min="0" max="48" value={changes[index]?.targetMinutes ?? ""}
              aria-label={`${player.name} target minutes`} onChange={(event) => update(player.slug, { targetMinutes: event.target.value ? event.target.valueAsNumber : null })} /></td>
          </tr>)}</tbody>
        </table>
      </div>
      <div className="panel-pad"><button className="action primary" type="submit" disabled={action.busy || !Object.keys(edits).length}>Save rotation</button></div>
    </form> : <Empty>This team has no players under contract.</Empty>}</Panel>
    <Panel title="Contract & roster moves"><div className="panel-pad stack">
      <label className="form-label">Player<select className="field" value={selected} onChange={(event) => setSelected(event.target.value)}>
        <option value="">Choose a player</option>{roster.map((item) => <option key={item.slug} value={item.slug}>{item.name}</option>)}
      </select></label>
      {active && <ContractEditor key={active.slug} player={active} fromTeam={team.abbreviation} onRelease={() => setSelected("")} />}
    </div></Panel>
  </>;
}

function ContractEditor({ player, fromTeam, onRelease }: { player: TeamDetail["roster"][number]; fromTeam: string; onRelease: () => void }) {
  const action = useOfficeAction("teams", "contracts", "free-agency", "trade-validation");
  const contract = useOfficeQuery(`office-contract:${player.slug}`, (signal) => api.player(player.slug, signal), 0, "contracts");
  const [salary, setSalary] = useState<number>();
  const [status, setStatus] = useState<string>();
  const [end, setEnd] = useState<string>();
  const [reason, setReason] = useState("");
  const [destination, setDestination] = useState("");
  const { names } = useTeams();
  const otherTeams = Object.fromEntries(Object.entries(names).filter(([team]) => team !== fromTeam));
  return <QueryView query={contract}>{({ contract }) => <form className="grid gap-3" onSubmit={async (event) => {
    event.preventDefault();
    const ok = await action.run(() => action.api.contract(player.slug, {
      salaryCost: salary ?? player.salaryCost, status: status ?? contract?.status ?? "ACTIVE",
      endSeasonYear: end === undefined ? contract?.endSeasonYear ?? null : end ? Number(end) : null, reason: reason.trim(),
    }), "Contract amended.", { title: `Amend ${player.name}’s contract?`, label: "Amend contract" });
    if (ok) {
      setReason("");
      setSalary(undefined);
      setStatus(undefined);
      setEnd(undefined);
    }
  }}>
    {action.error && <ErrorPanel error={action.error} />}
    <div className="office-form-grid">
      <label className="form-label">Salary cost<input className="field" type="number" min="1" required value={salary ?? player.salaryCost} onChange={(event) => setSalary(event.target.valueAsNumber)} /></label>
      <label className="form-label">Status<select className="field" value={status ?? contract?.status ?? "ACTIVE"} onChange={(event) => setStatus(event.target.value)}>
        <option value="ACTIVE">Active</option><option value="EXPIRING">Expiring</option>
      </select></label>
      <label className="form-label">Final season<input className="field" type="number" min={2026} value={end ?? contract?.endSeasonYear ?? ""} onChange={(event) => setEnd(event.target.value)} /></label>
    </div>
    <label className="form-label">Reason<input className="field" required value={reason} onChange={(event) => setReason(event.target.value)} /></label>
    <div className="cluster">
      <button className="action primary" type="submit" disabled={action.busy || !reason.trim()}>Amend contract</button>
      <button className="action danger" type="button" disabled={action.busy || !reason.trim()} onClick={async () => {
        if (await action.run(() => action.api.release(player.slug, reason.trim()), "Player released to free agency.", {
          title: `Release ${player.name}?`, detail: "The player will leave the roster and enter the free-agent pool.", label: "Release player", danger: true,
        })) onRelease();
      }}>Release player</button>
    </div>
    <div className="cluster items-end border-t border-line pt-3">
      <TeamSelect names={otherTeams} value={destination} onChange={setDestination} label="Correct assignment to" all="Choose destination" />
      <button className="action" type="button" disabled={action.busy || !destination || !reason.trim()} onClick={async () => {
        if (await action.run(() => action.api.correctRoster(destination, { playerSlug: player.slug, fromTeam, reason: reason.trim() }),
          "Roster assignment corrected.", {
            title: `Move ${player.name} to ${destination}?`, detail: "The existing contract moves with the player.", label: "Correct assignment",
          })) onRelease();
      }}>Correct assignment</button>
    </div>
  </form>}</QueryView>;
}

export function RostersPage() {
  return <TeamTool title="Rosters">{(data) => <RosterEditor key={data.team.abbreviation} {...data} />}</TeamTool>;
}

function TacticsEditor({ abbr, initial }: { abbr: string; initial: Tactics }) {
  const [edits, setEdits] = useState<Partial<Tactics>>({});
  const form = { ...initial, ...edits };
  const action = useOfficeAction("teams", "contracts", "free-agency", "trade-validation");
  function update<K extends keyof Tactics>(key: K, value: Tactics[K]) { setEdits((old) => ({ ...old, [key]: value })); }
  const sliders = [["Pace", "pace", -2], ["3-point emphasis", "threePointEmphasis", -2], ["Load management", "loadManagement", 0]] as const;
  const options = [["Defensive focus", "defensiveFocus", ["BALANCED", "PERIMETER", "INTERIOR"]], ["Development plan", "developmentPlan", ["BALANCED", "SHOOTING", "PLAYMAKING", "DEFENSE", "REBOUNDING"]]] as const;
  return <Panel title="Tactics">
    <form className="panel-pad stack" onSubmit={async (event) => {
      event.preventDefault();
      if (await action.run(() => action.api.tactics(abbr, form), "Tactics saved.", { title: "Apply team tactics?", label: "Apply tactics" })) setEdits({});
    }}>
      {action.error && <ErrorPanel error={action.error} />}
      <div className="office-form-grid">
        {sliders.map(([label, key, min]) => <label key={key} className="form-label">{label}
          <input className="field" type="number" required min={min} max={2} value={form[key]} onChange={(event) => update(key, event.target.valueAsNumber)} /></label>)}
        {options.map(([label, key, values]) => <label key={key} className="form-label">{label}
          <select className="field" value={form[key]} onChange={(event) => update(key, event.target.value)}>
            {values.map((value) => <option key={value} value={value}>{words(value)}</option>)}
          </select></label>)}
      </div>
      <label className="form-label">Staff notes<textarea className="field" value={form.notes ?? ""} onChange={(event) => update("notes", event.target.value || null)} /></label>
      <button className="action primary justify-self-start" type="submit" disabled={action.busy}>Save tactics</button>
    </form>
  </Panel>;
}

function StaffEditor({ abbr, initial }: { abbr: string; initial: Staff }) {
  const [edits, setEdits] = useState<Partial<Staff>>({});
  const form = { ...initial, ...edits };
  const action = useOfficeAction("teams", "contracts", "free-agency", "trade-validation");
  return <Panel title={words(initial.role)}>
    <form className="panel-pad stack" onSubmit={async (event) => {
      event.preventDefault();
      if (await action.run(() => action.api.staff(abbr, form), "Staff assignment saved.", { title: "Apply staff assignment?", label: "Apply staff" })) setEdits({});
    }}>
      {action.error && <ErrorPanel error={action.error} />}
      <div className="office-form-grid">
        <label className="form-label">Staff name<input className="field" value={form.name ?? ""} onChange={(event) => setEdits({ ...edits, name: event.target.value || null })} /></label>
        <label className="form-label">Quality<input className="field" type="number" min={0} max={10} required value={form.quality} onChange={(event) => setEdits({ ...edits, quality: event.target.valueAsNumber })} /></label>
      </div>
      <label className="form-label">Plan<textarea className="field" value={form.plan ?? ""} onChange={(event) => setEdits({ ...edits, plan: event.target.value || null })} /></label>
      <button className="action justify-self-start" type="submit" disabled={action.busy}>Save staff</button>
    </form>
  </Panel>;
}

export function TacticsPage() {
  return <TeamTool title="Tactics & staff">{({ team, tactics, staff }) => <>
    {tactics && <TacticsEditor key={team.abbreviation} abbr={team.abbreviation} initial={tactics} />}
    {staff.map((member) => <StaffEditor key={`${team.abbreviation}:${member.role}`} abbr={team.abbreviation} initial={member} />)}
  </>}</TeamTool>;
}
