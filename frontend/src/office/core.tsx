import { useEffect, useEffectEvent, useRef, useState } from "react";
import { Link, useSearchParams } from "react-router";
import type { Audit, Phase, SimulationJob, SimulationMode, Status } from "../api/types";
import { missing, seasonLabel, words } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { DataTable, Empty, ErrorPanel, PageTitle, Panel } from "../ui/ui";
import { TeamLink, TeamSelect } from "../public/components";
import { useTeams } from "../public/competition";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";

const phaseOrder: Phase[] = ["EXPANSION_DRAFT", "OFFSEASON", "DRAFT_LOTTERY", "DRAFT", "FREE_AGENCY", "REGULAR_SEASON", "PLAY_IN", "PLAYOFFS", "COMPLETE"];

function PhaseControl({ status }: { status: Status }) {
  const action = useOfficeAction();
  return <Panel title="Season phase" actions={<span className="eyebrow">{seasonLabel(status.seasonYear)} · Day {status.simDay}</span>}>
    <div className="panel-pad stack">
      <ol className="phase-stepper">
        {phaseOrder.filter((phase) => status.seasonYear === 2026 ? !["OFFSEASON", "DRAFT_LOTTERY", "FREE_AGENCY"].includes(phase) : phase !== "EXPANSION_DRAFT").map((phase) =>
          <li key={phase} aria-current={phase === status.phase ? "step" : undefined}>{words(phase)}</li>)}
      </ol>
      {action.error && <ErrorPanel error={action.error} />}
      <button className="action primary justify-self-start" type="button" disabled={action.busy} onClick={() => void action.run(
        () => action.api.phase({ confirmation: "ADVANCE", expectedPhase: status.phase }), "Season phase advanced.", {
          title: "Advance the season phase?", phrase: "ADVANCE", label: "Advance phase",
          detail: "The league server checks that picks, games and reveals required for this phase are complete.",
        },
      )}>Advance phase</button>
    </div>
  </Panel>;
}

function time(createdAt: string) {
  const parsed = new Date(createdAt);
  return Number.isNaN(parsed.valueOf()) ? missing : parsed.toLocaleString(undefined, { month: "short", day: "numeric", hour: "numeric", minute: "2-digit" });
}

function fieldLabel(key: string) {
  return words(key.replace(/([a-z0-9])([A-Z])/g, "$1 $2").replaceAll(".", " · "));
}

function auditChanges(before: unknown, after: unknown, field = ""): { field: string; before: unknown; after: unknown }[] {
  if (JSON.stringify(before) === JSON.stringify(after)) return [];
  const object = (value: unknown) => value !== null && typeof value === "object" && !Array.isArray(value) ?
    value as Record<string, unknown> : {};
  const previous = object(before);
  const next = object(after);
  const keys = [...new Set([...Object.keys(previous), ...Object.keys(next)])];
  return keys.length && (before == null || before === previous) && (after == null || after === next) ? keys.flatMap((key) => auditChanges(previous[key], next[key], field ? `${field}.${key}` : key)) :
    [{ field: field || "Value", before, after }];
}

function AuditValue({ value }: { value: unknown }) {
  if (value == null) return missing;
  if (typeof value === "boolean") return value ? "Yes" : "No";
  if (Array.isArray(value)) return value.length ? <details>
    <summary>{value.length} {value.length === 1 ? "item" : "items"}</summary>
    <ol className="audit-items">{value.map((item, index) => <li key={index}><AuditValue value={item} /></li>)}</ol>
  </details> : "None";
  if (typeof value === "object") return <dl>{Object.entries(value).map(([key, value]) =>
    <div key={key}><dt>{fieldLabel(key)}</dt><dd><AuditValue value={value} /></dd></div>)}</dl>;
  return String(value);
}

function AuditDiff({ before, after }: { before: unknown; after: unknown }) {
  const changes = auditChanges(before, after);
  return changes.length ? <table className="audit-diff">
    <thead><tr><th scope="col">Field</th><th scope="col">Before</th><th scope="col">After</th></tr></thead>
    <tbody>{changes.map((change) => <tr key={change.field}>
      <th scope="row">{fieldLabel(change.field)}</th><td><AuditValue value={change.before} /></td><td><AuditValue value={change.after} /></td>
    </tr>)}</tbody>
  </table> : <p className="mb-2 text-muted">No field changes recorded.</p>;
}

function AuditRows({ entries, actions }: { entries: Audit[]; actions?: (entry: Audit) => React.ReactNode }) {
  return entries.length ? <DataTable caption="League Office changes" rows={entries} rowKey={(entry) => entry.id} columns={[
    { id: "time", label: "Time", cell: (entry) => <time dateTime={entry.createdAt}>{time(entry.createdAt)}</time> },
    { id: "kind", label: "Action", cell: (entry) => <span className="badge">{words(entry.kind)}</span> },
    { id: "summary", label: "Summary", cell: (entry) => <details className="audit-details">
      <summary>{entry.summary}{entry.rolledBackById !== null && " · Rolled back"}</summary>
      <AuditDiff before={entry.before} after={entry.after} />
    </details> },
    { id: "note", label: "Actor note", cell: (entry) => entry.actorNote ?? missing },
    ...(actions ? [{ id: "recovery", label: "Recovery", cell: actions }] : []),
  ]} /> : <Empty>Audit entries appear after the first League Office action.</Empty>;
}

export function Dashboard() {
  const { api } = useOffice();
  const query = useOfficeQuery("overview", api.overview, 15_000);
  return <>
    <PageTitle title="Dashboard" />
    <QueryView query={query}>{({ status, pendingTrades, pendingBids, lastSimulation, audit }) => <>
      <PhaseControl status={status} />
      <div className="office-metrics">
        <Link className="panel panel-pad" to="/office/trades"><p className="eyebrow">Pending trades</p><strong className="display text-[48px]">{pendingTrades}</strong></Link>
        <Link className="panel panel-pad" to="/office/free-agency"><p className="eyebrow">Pending bids</p><strong className="display text-[48px]">{pendingBids}</strong></Link>
        <Link className="panel panel-pad" to="/office/simulate"><p className="eyebrow">Last simulation</p><p className="mt-2">{lastSimulation?.summary ?? "No completed runs in this season."}</p></Link>
      </div>
      <Panel title="Recent audit entries" actions={<Link className="action" to="/office/audit">Full audit log</Link>}><AuditRows entries={audit.slice(0, 10)} /></Panel>
    </>}</QueryView>
  </>;
}

const regular: [SimulationMode, string][] = [["DAY", "Day"], ["WEEK", "Week"], ["TO_DEADLINE", "To deadline"], ["TO_END_OF_SEASON", "To end of season"]];
const postseason: [SimulationMode, string][] = [["NEXT_GAME", "Next game"], ["FINISH_SERIES", "Finish series"], ["FINISH_ROUND", "Finish round"], ["FINISH_PLAYOFFS", "Finish playoffs"]];

function SimulationControls({ status, current, onStart }: { status: Status; current?: number; onStart: (job: SimulationJob) => void }) {
  const isPostseason = status.phase === "PLAY_IN" || status.phase === "PLAYOFFS";
  const modes = status.phase === "PLAY_IN" ? postseason.filter(([mode]) => mode === "NEXT_GAME" || mode === "FINISH_ROUND") : isPostseason ? postseason : regular;
  const [mode, setMode] = useState(modes[0]![0]);
  const [seriesId, setSeriesId] = useState<number>();
  const action = useOfficeAction();
  const enabled = isPostseason || status.phase === "REGULAR_SEASON";
  const privateGames = useOfficeQuery("simulation-series", (signal) => status.phase === "PLAYOFFS" ? action.api.playoffs(signal) : Promise.resolve(null));
  const series = new Map(privateGames.data?.games.filter((game) => game.status === "SCHEDULED" && game.seriesId !== null)
    .map((game) => [game.seriesId!, `${game.awayTeam} / ${game.homeTeam}`]));
  const preview = useOfficeQuery(`sim-preview:${mode}:${status.simDay}:${enabled}:${seriesId}`, (signal) =>
    enabled ? action.api.simulatePreview(mode, signal, mode === "FINISH_SERIES" ? seriesId : undefined) : Promise.resolve(null));
  const single = mode === "DAY" || mode === "NEXT_GAME";
  const finish = mode === "TO_END_OF_SEASON" || mode === "FINISH_PLAYOFFS";
  const count = preview.data?.gameCount;
  const detail = count !== undefined ? `Simulates ${count} ${count === 1 ? "game" : "games"}${preview.data?.fromDay != null ? `, days ${preview.data.fromDay}–${preview.data.toDay}` : ""}.` : "";
  async function start() {
    const job = await action.perform(() => action.api.simulate({ mode, seriesId: mode === "FINISH_SERIES" ? seriesId : undefined, confirmed: !single || undefined, confirmation: finish ? "FINISH" : undefined }), single ? undefined : {
      title: "Start simulation?", detail: `${detail} The League Office records a recovery snapshot first.`, label: "Simulate", phrase: finish ? "FINISH" : undefined,
    });
    if (job) onStart(job);
  }
  return <Panel title={isPostseason ? "Postseason controls" : "Regular season controls"}>
    <div className="panel-pad stack">
      {enabled ? <>
        <div className="cluster" role="group" aria-label="Simulation span">
          {modes.map(([value, label]) => <button key={value} type="button" className="action" aria-pressed={mode === value} onClick={() => setMode(value)}>{label}</button>)}
        </div>
        {mode === "FINISH_SERIES" && series.size > 0 && <label className="form-label max-w-72">Series
          <select className="field" value={seriesId ?? ""} onChange={(event) => setSeriesId(Number(event.target.value) || undefined)}>
            <option value="">Next scheduled series</option>
            {[...series].map(([id, label]) => <option value={id} key={id}>{label}</option>)}
          </select>
        </label>}
        <QueryView query={preview} rows={2}>{(data) => data && <div><p>{detail}</p>
          <p className="text-muted">A recovery snapshot is created before each run.</p></div>}</QueryView>
        {action.error && <ErrorPanel error={action.error} />}
        <button className="action primary justify-self-start" type="button" disabled={!count || action.busy || current !== undefined} onClick={() => void start()}>Start simulation</button>
      </> : <Empty>Simulation controls open when the league reaches the regular season or playoffs.</Empty>}
    </div>
  </Panel>;
}

const jobStorage = "league-office-simulation-job";

function JobProgress({ id, initial, polling, finished, dismiss }: { id: number; initial?: SimulationJob; polling: boolean; finished: () => void; dismiss: () => void }) {
  const action = useOfficeAction();
  const reported = useRef(false);
  const query = useOfficeQuery(`job:${id}`, (signal) => action.api.job(id, signal), polling ? 1000 : 0);
  const job = query.data ?? initial;
  const status = job?.status;
  const isPostseason = postseason.some(([mode]) => mode === job?.mode);
  const notify = useEffectEvent((result: SimulationJob) => {
    finished();
    if (result.auditId !== null) action.changed({ auditId: result.auditId, undoable: true },
      result.status === "COMPLETED" ? "Simulation completed." : "Simulation stopped. Committed games are kept.");
  });
  useEffect(() => {
    if (!job || job.status === "RUNNING" || reported.current) return;
    reported.current = true;
    notify(job);
  }, [job]);
  async function cancel() {
    const result = await action.perform(() => action.api.cancelJob(id));
    if (result) query.retry();
  }
  return <Panel title={status === "RUNNING" ? "Simulation in progress" : "Simulation result"}>
    <div className="panel-pad stack">
      {query.error && <ErrorPanel error={query.error} retry={query.retry} />}
      {action.error && <ErrorPanel error={action.error} />}
      {job?.error && <ErrorPanel error={job.error.message} />}
      {job && <>
        <label className="grid gap-2"><span>{words(job.status)} · {job.completedGames}/{job.gameCount} games</span>
          <progress className="simulation-progress" value={job.completedGames} max={Math.max(1, job.gameCount)} />
        </label>
        {job.status === "RUNNING" && <button className="action danger justify-self-start" type="button" disabled={action.busy} onClick={() => void cancel()}>Cancel after this batch</button>}
        {job.status !== "RUNNING" && job.completedGames > 0 && <div className="cluster">
          {isPostseason ? <Link className="action" to="/playoffs">View released playoff results</Link> :
            job.fromDay !== null && job.toDay !== null && <Link className="action"
              to={`/schedule?fromDay=${job.fromDay}&toDay=${job.toDay}`}>
              {job.fromDay === job.toDay ? `View day ${job.fromDay}` : `View days ${job.fromDay}–${job.toDay}`}
            </Link>}
        </div>}
      </>}
      {(!job || job.status !== "RUNNING") && <button className="action justify-self-start" type="button" onClick={dismiss}>Dismiss run</button>}
    </div>
  </Panel>;
}

function ReleaseResults() {
  const action = useOfficeAction();
  const query = useOfficeQuery("pending-reveals", action.api.playoffs, 5000);
  return <Panel title="Postseason release">
    <div className="panel-pad stack">
      {action.error && <ErrorPanel error={action.error} />}
      <QueryView query={query}>{({ games }) => {
        const pending = games.filter((game) => game.status === "FINAL" && !game.revealed);
        return pending.length ? <>
          <p className="text-muted">{pending.length} {pending.length === 1 ? "game awaits" : "games await"} release.</p>
          <ul className="divide-y divide-line">{pending.map((game) => <li key={game.id} className="cluster min-h-11">
            <span>Day {game.day}</span><TeamLink abbr={game.awayTeam} /><strong>{game.awayScore}–{game.homeScore}</strong><TeamLink abbr={game.homeTeam} />
          </li>)}</ul>
          <button type="button" className="action primary justify-self-start" disabled={action.busy} onClick={() => void action.run(
            () => action.api.revealGames(pending.map(({ id }) => id)), "Postseason results revealed.", {
              title: "Reveal postseason results?", detail: "These finals will appear on the projector and delegate site.", label: "Reveal results",
            },
          )}>Reveal {pending.length} {pending.length === 1 ? "game" : "games"}</button>
        </> : <Empty>Completed postseason games appear here until released.</Empty>;
      }}</QueryView>
    </div>
  </Panel>;
}

export function SimulatePage() {
  const office = useOffice();
  const overview = useOfficeQuery("sim-overview", office.api.overview, 15_000);
  const [job, setJob] = useState<SimulationJob>();
  const [jobId, setJobId] = useState(() => Number(sessionStorage.getItem(jobStorage)) || undefined);
  const [running, setRunning] = useState(jobId !== undefined);
  return <>
    <PageTitle title="Simulate" detail="Preview batches, record a snapshot and release postseason results." />
    <QueryView query={overview}>{({ status }) => <><SimulationControls key={status.phase} status={status} current={running ? jobId : undefined} onStart={(next) => {
      setJob(next);
      setJobId(next.id);
      setRunning(true);
      sessionStorage.setItem(jobStorage, String(next.id));
    }} />{["PLAY_IN", "PLAYOFFS"].includes(status.phase) && <ReleaseResults />}</>}</QueryView>
    {jobId !== undefined && <JobProgress key={jobId} id={jobId} initial={job} polling={running} finished={() => {
      setRunning(false);
      sessionStorage.removeItem(jobStorage);
    }} dismiss={() => {
      setJob(undefined);
      setJobId(undefined);
      setRunning(false);
      sessionStorage.removeItem(jobStorage);
    }} />}
  </>;
}

const kinds = ["TRADE_APPROVED", "FREE_AGENT_SIGNED", "DRAFT_SELECTION", "EXPANSION_SELECTION", "ROSTER_EDIT", "CONTRACT_EDIT", "SETTINGS_EDIT", "PHASE_CHANGE", "SIM_RUN", "POPULARITY_EDIT", "SNAPSHOT_CREATED", "ROLLBACK"];

function isManualSnapshot(entry: Audit) {
  return entry.kind === "SNAPSHOT_CREATED" || entry.kind === "SNAPSHOT" || (typeof entry.after === "object" && entry.after !== null &&
    "action" in entry.after && entry.after.action === "SNAPSHOT");
}

export function AuditPage() {
  const [params, setParams] = useSearchParams();
  const team = params.get("team") ?? "";
  const kind = params.get("kind") ?? "";
  const offset = Math.max(0, Number(params.get("offset")) || 0);
  const [reason, setReason] = useState("");
  const action = useOfficeAction();
  const { names } = useTeams();
  const query = useOfficeQuery(`audit:${team}:${kind}:${offset}`, (signal) => action.api.audit({ team, kind, offset, limit: 30 }, signal));
  const latest = useOfficeQuery("audit-latest", (signal) => action.api.audit({ limit: 50 }, signal));
  const latestId = latest.data?.entries.find((entry) => entry.rolledBackById === null && !isManualSnapshot(entry))?.id;

  function change(key: string, value: string | number) {
    const next = new URLSearchParams(params);
    if (key !== "offset") next.delete("offset");
    if (value) next.set(key, String(value)); else next.delete(key);
    setParams(next);
  }

  async function rollback(id: number) {
    const preview = await action.perform(() => action.api.snapshot(id));
    if (!preview) return;
    let rollbackReason = "";
    await action.run(() => action.api.rollback(id, "ROLLBACK", rollbackReason), "Snapshot restored.", {
      title: "Roll back to this snapshot?", phrase: "ROLLBACK", label: "Roll back", danger: true,
      reason: { label: "Rollback reason", accept: (value) => { rollbackReason = value; } },
      detail: <><p>{preview.snapshot.summary}</p><p className="mt-2">The following changes will be discarded:</p>
        {preview.affectedEntries.length ? <ul className="ml-5 list-disc">{preview.affectedEntries.map((entry) => <li key={entry.id}>{entry.summary}</li>)}</ul> : <p>No later changes.</p>}</>,
    });
  }
  return <>
    <PageTitle title="Audit log" detail="Inspect League Office actions and restore a recovery snapshot." />
    <div className="panel panel-pad flex flex-wrap items-end gap-3">
      <TeamSelect names={names} value={team} onChange={(value) => change("team", value)} />
      <label className="form-label">Action type<select className="field" value={kind} onChange={(event) => change("kind", event.target.value)}>
        <option value="">All actions</option>{kinds.map((value) => <option key={value} value={value}>{words(value)}</option>)}
      </select></label>
    </div>
    {action.error && <ErrorPanel error={action.error} />}
    <Panel title="Changes">
      <QueryView query={query}>{({ entries, nextOffset }) => <>
        <AuditRows entries={entries} actions={(entry) => entry.rolledBackById === null && entry.hasSnapshot && entry.id === latestId ?
          <button className="action" type="button" disabled={action.busy} onClick={() => void action.run(() => action.api.undo(entry.id), "Change undone.", {
            title: "Undo the latest change?", detail: entry.summary, label: "Undo",
          })}>Undo</button> : entry.hasSnapshot && entry.rolledBackById === null ?
          <button className="action danger" type="button" disabled={action.busy} onClick={() => void rollback(entry.id)}>Roll back to here</button> : missing} />
        {(offset > 0 || nextOffset !== null) && <div className="cluster panel-pad">
          <button className="action" type="button" disabled={!offset} onClick={() => change("offset", Math.max(0, offset - 30))}>Previous entries</button>
          <button className="action" type="button" disabled={nextOffset === null} onClick={() => change("offset", nextOffset ?? 0)}>Next entries</button>
        </div>}
      </>}</QueryView>
    </Panel>
    <Panel title="Manual snapshot"><form className="panel-pad flex flex-wrap items-end gap-3" onSubmit={async (event) => {
      event.preventDefault();
      if (await action.run(() => action.api.saveSnapshot(reason.trim()), "Snapshot saved.")) setReason("");
    }}>
      <label className="form-label min-w-56">Reason<input className="field" required value={reason} onChange={(event) => setReason(event.target.value)} /></label>
      <button className="action" type="submit" disabled={action.busy || !reason.trim()}>Save snapshot</button>
    </form></Panel>
  </>;
}

export function TeamChips({ teams }: { teams: string[] }) {
  return <div className="cluster">{teams.map((team) => <TeamLink key={team} abbr={team} />)}</div>;
}
