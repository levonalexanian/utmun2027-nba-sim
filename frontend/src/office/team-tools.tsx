import { useState, type FormEvent, type ReactNode } from "react";
import { api } from "../api/client";
import type { Contract, Rotation, Staff, Status, Tactics, TeamDetail } from "../api/types";
import { CapMeter } from "../public/components";
import { words } from "../ui/format";
import { OfficeQueryView } from "./query-view";
import { Empty, ErrorPanel, PageTitle, Panel } from "../ui/ui";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";
import { OfficeTeamSelect } from "./fields";

const rosterPhases: Status["phase"][] = ["OFFSEASON", "FREE_AGENCY", "DRAFT", "REGULAR_SEASON"];

function TeamTool({ title, empty, children }: { title: string; empty: string; children: (team: TeamDetail) => ReactNode }) {
  const [team, setTeam] = useState("");
  const { busy } = useOffice();
  const query = useOfficeQuery(`office-team:${team}`, (signal) => team ? api.team(team, signal) : Promise.resolve(null), 0, "teams");
  return <>
    <PageTitle title={title} actions={<fieldset disabled={busy}><OfficeTeamSelect value={team} onChange={setTeam} all="Choose a team" /></fieldset>} />
    <OfficeQueryView query={query}>{(data) => data ? <fieldset className="stack min-w-0" disabled={query.refreshing || Boolean(query.error)}>{children(data)}</fieldset> : <Panel><Empty>{empty}</Empty></Panel>}</OfficeQueryView>
  </>;
}

function RosterEditor({ team, cap, roster, status }: TeamDetail & { status: Status }) {
  const action = useOfficeAction("teams");
  const [edits, setEdits] = useState<Record<string, Partial<Rotation>>>({});
  const [selected, setSelected] = useState("");
  const active = roster.find((item) => item.slug === selected);
  const canRotate = rosterPhases.includes(status.phase) || status.phase === "PLAY_IN" || status.phase === "PLAYOFFS";
  const rows = roster.map((player) => ({
    player,
    rotation: {
      playerSlug: player.slug, rotationOrder: player.rotationOrder, isStarter: player.isStarter,
      targetMinutes: player.targetMinutes, ...edits[player.slug],
    },
  }));
  const starters = rows.filter(({ rotation }) => rotation.isStarter).length;
  const minutes = rows.reduce((total, { rotation }) => total + (rotation.targetMinutes ?? 0), 0);
  const orderCounts = new Map<number, number>();
  for (const { rotation } of rows) {
    const order = rotation.rotationOrder;
    if (order !== null) orderCounts.set(order, (orderCounts.get(order) ?? 0) + 1);
  }
  const duplicates = [...orderCounts].filter(([, count]) => count > 1).map(([order]) => order).sort((a, b) => a - b);
  const { maxStarters = 5, regulationMinutes = 48 } = cap;
  const totalMinutes = maxStarters * regulationMinutes;
  const valid = starters <= maxStarters && minutes <= totalMinutes && !duplicates.length;
  const changed = rows.some(({ player, rotation }) => player.rotationOrder !== rotation.rotationOrder ||
    player.isStarter !== rotation.isStarter || player.targetMinutes !== rotation.targetMinutes);
  function update(slug: string, values: Partial<Rotation>) {
    setEdits((old) => ({ ...old, [slug]: { ...old[slug], ...values } }));
  }
  async function save(event: FormEvent) {
    event.preventDefault();
    if (action.busy || !canRotate || !valid || !changed) return;
    if (await action.run(() => action.api.rotation(team.abbreviation, rows.map(({ rotation }) => rotation), roster), "Rotation saved.", {
      title: "Save rotation?", label: "Save rotation",
    })) setEdits({});
  }
  return <>
    <Panel title={team.name}><div className="panel-pad"><CapMeter cap={cap} abbr={team.abbreviation} /></div></Panel>
    {action.error && <ErrorPanel error={action.error} />}
    <Panel title="Rotation">{rows.length > 0 ? <form onSubmit={save}>
      <fieldset disabled={!canRotate || action.busy}>
        <div className="table-scroll" tabIndex={0} role="region" aria-label="Roster rotation">
          <table className="stats-table"><caption className="sr-only">Edit roster rotation</caption>
            <thead><tr><th scope="col" className="pinned">Player</th><th scope="col">Position</th><th scope="col">Order</th><th scope="col">Starter</th><th scope="col">Target minutes</th></tr></thead>
            <tbody>{rows.map(({ player, rotation }) => <tr key={player.slug}>
              <th scope="row" className="pinned">{player.name}</th><td>{player.position}</td>
              <td><input className="field rotation-field max-w-20" type="number" min="1" max={cap.rosterMax} value={rotation.rotationOrder ?? ""}
                aria-label={`${player.name} rotation order`} aria-invalid={rotation.rotationOrder !== null && duplicates.includes(rotation.rotationOrder)}
                onChange={(event) => update(player.slug, { rotationOrder: event.target.value ? event.target.valueAsNumber : null })} /></td>
              <td><label className="rotation-starter flex w-11 items-center justify-center"><input type="checkbox" className="accent-accent" checked={rotation.isStarter} aria-label={`${player.name} starter`}
                onChange={(event) => update(player.slug, { isStarter: event.target.checked })} /></label></td>
              <td><input className="field rotation-field max-w-24" type="number" min="0" max={regulationMinutes} value={rotation.targetMinutes ?? ""}
                aria-label={`${player.name} target minutes`} onChange={(event) => update(player.slug, { targetMinutes: event.target.value ? event.target.valueAsNumber : null })} /></td>
            </tr>)}</tbody>
          </table>
        </div>
        <div className="panel-pad stack">
          <p className={valid ? "text-muted" : "text-loss"} role="status">
            {starters}/{maxStarters} starters · {minutes}/{totalMinutes} assigned minutes{duplicates.length > 0 && ` · Duplicate orders ${duplicates.join(", ")}`}
          </p>
          {canRotate && <button className="action primary justify-self-start" type="submit" disabled={!valid || !changed}>Save rotation</button>}
        </div>
      </fieldset>
      {!canRotate && <p className="panel-pad text-muted">Rotation changes are closed in {words(status.phase).toLowerCase()}.</p>}
    </form> : <Empty>This team has no players under contract.</Empty>}</Panel>
    <Panel title="Contract & roster moves"><div className="panel-pad stack">
      <label className="form-label">Player<select className="field" disabled={action.busy} value={selected} onChange={(event) => setSelected(event.target.value)}>
        <option value="">Choose a player</option>{roster.map((item) => <option key={item.slug} value={item.slug}>{item.name}</option>)}
      </select></label>
      {active && <ContractEditor key={active.slug} player={active} fromTeam={team.abbreviation} league={status} onRelease={() => setSelected("")} />}
    </div></Panel>
  </>;
}

type ContractPatch = Partial<Pick<Contract, "salaryCost" | "status" | "endSeasonYear">> & { reason: string };

function ContractEditor({ player, fromTeam, league, onRelease }: {
  player: TeamDetail["roster"][number]; fromTeam: string; league: Status; onRelease: () => void;
}) {
  const action = useOfficeAction("teams", "contracts", "free-agency", "trade-validation");
  const current = useOfficeQuery(`office-contract:${player.slug}`, (signal) => api.player(player.slug, signal), 0, "contracts");
  const settings = useOfficeQuery("contract-settings", action.api.settings, 0, "settings");
  const [salary, setSalary] = useState<string>();
  const [status, setStatus] = useState<Contract["status"]>();
  const [end, setEnd] = useState<string>();
  const [reason, setReason] = useState("");
  const [destination, setDestination] = useState("");
  const canAmend = rosterPhases.includes(league.phase);
  const canMove = canAmend && !(league.phase === "REGULAR_SEASON" && league.tradeDeadlinePassed);
  const canAct = !action.busy && !current.refreshing && !current.error && Boolean(reason.trim());
  async function ensureTeam() {
    const latest = await api.player(player.slug);
    if (latest.player.team !== fromTeam) throw new Error(`${player.name} has moved. Reopen the player from the current roster.`);
  }
  return <OfficeQueryView query={current}>{({ contract }) => {
    const initialSalary = contract?.salaryCost ?? player.salaryCost;
    const initialStatus = contract?.status ?? "ACTIVE";
    const initialEnd = contract?.endSeasonYear ?? null;
    const editedEnd = end === undefined ? initialEnd : end ? Number(end) : null;
    const finalStatus = status ?? initialStatus;
    const patch: ContractPatch = { reason: reason.trim() };
    if (salary !== undefined && Number(salary) !== initialSalary) patch.salaryCost = Number(salary);
    if (status !== undefined && status !== initialStatus) patch.status = status;
    if (end !== undefined && editedEnd !== initialEnd) patch.endSeasonYear = editedEnd;
    const minimumYear = Math.max(league.seasonYear, contract?.startSeasonYear ?? league.seasonYear);
    const requiresEnd = finalStatus === "EXPIRING" && editedEnd === null;
    const amend = canAmend && canAct && !requiresEnd && Object.keys(patch).length > 1;
    return <form onSubmit={async (event) => {
      event.preventDefault();
      if (!amend) return;
      if (await action.run(async () => {
        await ensureTeam();
        return action.api.contract(player.slug, { ...patch, fromTeam });
      }, "Contract amended.", { title: `Amend ${player.name}’s contract?`, label: "Amend contract" })) {
        setReason("");
        setSalary(undefined);
        setStatus(undefined);
        setEnd(undefined);
      }
    }}>
      <fieldset className="grid gap-3" disabled={action.busy || current.refreshing || Boolean(current.error)}>
        {action.error && <ErrorPanel error={action.error} />}
        <fieldset className="office-form-grid" disabled={!canAmend}>
          <label className="form-label">Salary cost<input className="field" type="number" min={1}
            max={patch.salaryCost === undefined ? undefined : settings.data?.maxIndividualSalary} required value={salary ?? initialSalary} onChange={(event) => setSalary(event.target.value)} /></label>
          <label className="form-label">Status<select className="field" value={finalStatus} onChange={(event) => setStatus(event.target.value as Contract["status"])}>
            <option value="ACTIVE">Active</option><option value="EXPIRING">Expiring</option>
          </select></label>
          <label className="form-label">Final season<input className="field" type="number" min={patch.endSeasonYear === undefined ? undefined : minimumYear}
            max={9999} value={end ?? initialEnd ?? ""} onChange={(event) => setEnd(event.target.value)} /></label>
        </fieldset>
        {requiresEnd && <p className="text-loss" role="alert">Expiring contracts require a final season.</p>}
        {(canAmend || canMove) && <label className="form-label">Reason<input className="field" required value={reason} onChange={(event) => setReason(event.target.value)} /></label>}
        {!canAmend && <p className="text-muted">Contract amendments are closed in {words(league.phase).toLowerCase()}.</p>}
        <div className="cluster">
          {canAmend && <button className="action primary" type="submit" disabled={!amend}>Amend contract</button>}
          {canMove && <button className="action danger" type="button" disabled={!canAct} onClick={async () => {
            if (await action.run(async () => {
              await ensureTeam();
              return action.api.release(player.slug, reason.trim(), fromTeam);
            }, "Player released to free agency.", {
              title: `Release ${player.name}?`, detail: "The player will leave the roster and enter the free-agent pool.", label: "Release player", danger: true,
            })) onRelease();
          }}>Release player</button>}
        </div>
        {canMove ? <div className="cluster items-end border-t border-line pt-3">
          <OfficeTeamSelect filter={(team) => team !== fromTeam} value={destination} onChange={setDestination} label="Correct assignment to" all="Choose destination" />
          <button className="action" type="button" disabled={!canAct || !destination} onClick={async () => {
            if (await action.run(() => action.api.correctRoster(destination, { playerSlug: player.slug, fromTeam, reason: reason.trim() }),
              "Roster assignment corrected.", {
                title: `Move ${player.name} to ${destination}?`, detail: "The existing contract moves with the player.", label: "Correct assignment",
              })) onRelease();
          }}>Correct assignment</button>
        </div> : <p className="text-muted">{canAmend ? "The trade deadline has closed roster moves." : "Roster moves are closed in this phase."}</p>}
      </fieldset>
    </form>;
  }}</OfficeQueryView>;
}

export function RostersPage() {
  const { api } = useOffice();
  const overview = useOfficeQuery("roster-overview", api.overview, 15_000);
  return <TeamTool title="Rosters" empty="Select a team to edit its roster.">{(data) =>
    <OfficeQueryView query={overview}>{({ status }) =>
      <RosterEditor key={`${data.team.abbreviation}:${status.seasonYear}`} {...data} status={status} />}</OfficeQueryView>}
  </TeamTool>;
}

const defaultTactics: Tactics = { pace: 0, threePointEmphasis: 0, defensiveFocus: "BALANCED", loadManagement: 0, developmentPlan: "BALANCED", notes: null };
const numericFields = [["Pace", "pace", -2], ["3-point emphasis", "threePointEmphasis", -2], ["Load management", "loadManagement", 0]] as const;
const tacticOptions = [["Defensive focus", "defensiveFocus", ["BALANCED", "PERIMETER", "INTERIOR"]], ["Development plan", "developmentPlan", ["BALANCED", "SHOOTING", "PLAYMAKING", "DEFENSE", "REBOUNDING"]]] as const;
const textSize = (value: string | null) => new TextEncoder().encode(value ?? "").length;
const optionalText = (value: string | null) => value?.trim() || null;

function TacticsEditor({ abbr, initial }: { abbr: string; initial: Tactics | null }) {
  const [edits, setEdits] = useState<Partial<Tactics>>({});
  const form = { ...(initial ?? defaultTactics), ...edits };
  const request = { ...form, notes: optionalText(form.notes) };
  const action = useOfficeAction("teams");
  const dirty = !initial || (Object.keys(request) as (keyof Tactics)[]).some((key) => initial[key] !== request[key]);
  const tooLong = textSize(request.notes) > 1000;
  function update<K extends keyof Tactics>(key: K, value: Tactics[K]) { setEdits((old) => ({ ...old, [key]: value })); }
  return <Panel title="Tactics">
    <form className="panel-pad" onSubmit={async (event) => {
      event.preventDefault();
      if (!dirty || tooLong || action.busy) return;
      if (await action.run(() => action.api.tactics(abbr, request, initial), "Tactics saved.", { title: "Apply team tactics?", label: "Apply tactics" })) setEdits({});
    }}>
      <fieldset className="stack" disabled={action.busy}>
        {action.error && <ErrorPanel error={action.error} />}
        <div className="office-form-grid">
          {numericFields.map(([label, key, min]) => <label key={key} className="form-label">{label}
            <input className="field" type="number" required min={min} max={2} value={Number.isNaN(form[key]) ? "" : form[key]} onChange={(event) => update(key, event.target.valueAsNumber)} /></label>)}
          {tacticOptions.map(([label, key, values]) => <label key={key} className="form-label">{label}
            <select className="field" value={form[key]} onChange={(event) => update(key, event.target.value as Tactics[typeof key])}>
              {values.map((value) => <option key={value} value={value}>{words(value)}</option>)}
            </select></label>)}
        </div>
        <label className="form-label">Tactics notes<textarea className="field" aria-invalid={tooLong} maxLength={1000} value={form.notes ?? ""} onChange={(event) => update("notes", event.target.value)} /></label>
        {tooLong && <p className="text-loss" role="alert">Tactics notes are limited to 1,000 bytes.</p>}
        <button className="action primary justify-self-start" type="submit" disabled={!dirty || tooLong}>Save tactics</button>
      </fieldset>
    </form>
  </Panel>;
}

const staffRoles = ["HEAD_COACH", "DEVELOPMENT", "NUTRITION"] as const;

function StaffEditor({ abbr, role, initial }: { abbr: string; role: typeof staffRoles[number]; initial?: Staff }) {
  const [edits, setEdits] = useState<Partial<Staff>>({});
  const form = { role, name: null, quality: 5, plan: null, ...initial, ...edits };
  const request = { ...form, name: optionalText(form.name), plan: optionalText(form.plan) };
  const action = useOfficeAction("teams");
  const dirty = !initial || initial.name !== request.name || initial.quality !== request.quality || initial.plan !== request.plan;
  const nameTooLong = textSize(request.name) > 100;
  const planTooLong = textSize(request.plan) > 1000;
  return <Panel title={words(role)}>
    <form className="panel-pad" onSubmit={async (event) => {
      event.preventDefault();
      if (!dirty || nameTooLong || planTooLong || action.busy) return;
      if (await action.run(() => action.api.staff(abbr, request, initial ?? null), "Staff assignment saved.", { title: "Apply staff assignment?", label: "Apply staff" })) setEdits({});
    }}>
      <fieldset className="stack" disabled={action.busy}>
        {action.error && <ErrorPanel error={action.error} />}
        <div className="office-form-grid">
          <label className="form-label">Staff name<input className="field" aria-invalid={nameTooLong} maxLength={100} value={form.name ?? ""} onChange={(event) => setEdits({ ...edits, name: event.target.value })} /></label>
          <label className="form-label">Quality<input className="field" type="number" min={0} max={10} required value={Number.isNaN(form.quality) ? "" : form.quality} onChange={(event) => setEdits({ ...edits, quality: event.target.valueAsNumber })} /></label>
        </div>
        <label className="form-label">Plan (public)<textarea className="field" aria-invalid={planTooLong} maxLength={1000} value={form.plan ?? ""} onChange={(event) => setEdits({ ...edits, plan: event.target.value })} /></label>
        {(nameTooLong || planTooLong) && <p className="text-loss" role="alert">Staff names are limited to 100 bytes and plans to 1,000 bytes.</p>}
        <button className="action justify-self-start" type="submit" disabled={!dirty || nameTooLong || planTooLong}>Save staff</button>
      </fieldset>
    </form>
  </Panel>;
}

export function TacticsPage() {
  return <TeamTool title="Tactics & staff" empty="Select a team to edit its tactics and staff.">{({ team, tactics, staff }) => {
    const byRole = new Map(staff.map((member) => [member.role, member]));
    return <>
      <TacticsEditor key={team.abbreviation} abbr={team.abbreviation} initial={tactics} />
      {staffRoles.map((role) => <StaffEditor key={`${team.abbreviation}:${role}`} abbr={team.abbreviation} role={role} initial={byRole.get(role)} />)}
    </>;
  }}</TeamTool>;
}
