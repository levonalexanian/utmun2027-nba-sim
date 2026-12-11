import { useEffect, useEffectEvent, useRef, useState } from "react";
import { Link } from "react-router";
import { ApiError } from "../api/transport";
import type { Game, SimulationJob, SimulationMode, SimulationPreview, Status } from "../api/types";
import { words } from "../ui/format";
import { OfficeQueryView } from "./query-view";
import { Empty, ErrorPanel, PageTitle, Panel } from "../ui/ui";
import { TeamLink } from "../public/components";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";

const regular: [SimulationMode, string][] = [["DAY", "Day"], ["WEEK", "Week"], ["TO_DEADLINE", "To deadline"], ["TO_END_OF_SEASON", "To end of season"]];
const postseason: [SimulationMode, string][] = [["NEXT_GAME", "Next game"], ["FINISH_SERIES", "Finish series"], ["FINISH_ROUND", "Finish round"], ["FINISH_PLAYOFFS", "Finish playoffs"]];
const isPostseason = (phase: Status["phase"]) => phase === "PLAY_IN" || phase === "PLAYOFFS";

function describePreview(preview: SimulationPreview & { upperBound?: boolean }) {
  const { gameCount, fromDay, toDay, upperBound } = preview;
  if (gameCount === 0) return `Advances the calendar through day ${toDay}. No games are scheduled in this span.`;
  const games = `${gameCount} ${gameCount === 1 ? "game" : "games"}`;
  if (upperBound) return `Simulates ${games} at most, from day ${fromDay} through at most day ${toDay}.`;
  return `Simulates ${games}, days ${fromDay}–${toDay}.`;
}

function SimulationControls({ status, games, gamesReady, onStart }: {
  status: Status; games: Game[]; gamesReady: boolean; onStart: (job: SimulationJob) => void;
}) {
  const post = isPostseason(status.phase);
  const modes = status.phase === "PLAY_IN" ? postseason.filter(([mode]) => mode === "NEXT_GAME" || mode === "FINISH_ROUND") : post ? postseason : regular;
  const [mode, setMode] = useState(modes[0]![0]);
  const [seriesId, setSeriesId] = useState<number>();
  const action = useOfficeAction();
  const scheduled = games.filter((game) => game.status === "SCHEDULED" && game.stage === status.phase);
  const series = new Map(scheduled.flatMap((game) =>
    game.seriesId === null ? [] : [[game.seriesId, `${game.awayTeam} / ${game.homeTeam}`] as const]));
  const effectiveSeries = mode === "FINISH_SERIES" && seriesId !== undefined && series.has(seriesId) ? seriesId : undefined;
  const scheduleKey = post ? scheduled.map((game) => game.id).join(",") : status.simDay;
  const preview = useOfficeQuery(`sim-preview:${status.seasonYear}:${mode}:${scheduleKey}:${effectiveSeries}`, (signal) =>
    action.api.simulatePreview(mode, signal, effectiveSeries), 0, "simulation");
  const single = mode === "DAY" || mode === "NEXT_GAME";
  const finish = mode === "TO_END_OF_SEASON" || mode === "FINISH_PLAYOFFS";
  const ready = Boolean(preview.data && !preview.error && !preview.loading && gamesReady && !action.busy && !action.receipt);
  async function start(detail: string) {
    await action.perform(async () => {
      const job = await action.api.simulate({ mode, seriesId: effectiveSeries, confirmed: !single || undefined, confirmation: finish ? "FINISH" : undefined });
      onStart(job);
    }, single ? undefined : {
      title: "Start simulation?", detail: `${detail} The League Office records a recovery snapshot first.`, label: "Simulate", phrase: finish ? "FINISH" : undefined,
    });
  }
  return <Panel title={post ? "Postseason controls" : "Regular season controls"}>
    <div className="panel-pad stack">
      <div className="cluster" role="group" aria-label="Simulation span">
        {modes.map(([value, label]) => <button key={value} type="button" className="action" disabled={action.busy} aria-pressed={mode === value} onClick={() => setMode(value)}>{label}</button>)}
      </div>
      {mode === "FINISH_SERIES" && series.size > 0 && <label className="form-label max-w-72">Series
        <select className="field" disabled={action.busy} value={effectiveSeries ?? ""} onChange={(event) => setSeriesId(Number(event.target.value) || undefined)}>
          <option value="">Next scheduled series</option>
          {[...series].map(([id, label]) => <option value={id} key={id}>{label}</option>)}
        </select>
      </label>}
      <OfficeQueryView query={preview} rows={2}>{(data) => <div><p>{describePreview(data)}</p>
        <p className="text-muted">A recovery snapshot is created before each run.</p></div>}</OfficeQueryView>
      {action.error && <ErrorPanel error={action.error} />}
      <button className="action primary justify-self-start" type="button" disabled={!ready} onClick={() => {
        if (ready && preview.data) void start(describePreview(preview.data));
      }}>Start simulation</button>
    </div>
  </Panel>;
}

function CommittedGames({ job, games }: { job: SimulationJob; games: Game[] }) {
  const post = postseason.some(([mode]) => mode === job.mode);
  const gameById = new Map(games.map((game) => [game.id, game]));
  return <details open={post || job.gameIds.length === 1}>
    <summary className="min-h-11 py-2">Committed box scores · {job.gameIds.length}</summary>
    <ul className="office-scroll-list divide-y divide-line">
      {job.gameIds.map((id) => {
        const game = gameById.get(id);
        const label = game ? `Day ${game.day} · ${game.awayTeam} at ${game.homeTeam}` : `Game #${id}`;
        return <li key={id} className="cluster min-h-11">
          {!post || game?.revealed ? <Link className="action" to={`/games/${id}`}>{label}</Link> : <>
            <span>{label}</span><span className="badge">{game ? "Awaiting release" : "Release status unavailable"}</span>
          </>}
        </li>;
      })}
    </ul>
  </details>;
}

function JobProgress({ id, initial, finish, missing }: {
  id: number; initial?: SimulationJob;
  finish: (result: SimulationJob) => void; missing: () => void;
}) {
  const action = useOfficeAction();
  const query = useOfficeQuery(`job:${id}`, (signal) => action.api.job(id, signal), 1000);
  const [cancelled, setCancelled] = useState(false);
  const job = query.data ?? initial;
  const notify = useEffectEvent((result: SimulationJob) => {
    finish(result);
    if (result.auditId !== null) action.changed({ auditId: result.auditId, undoable: true },
      result.status === "COMPLETED" ? "Simulation completed." : "Simulation stopped. Committed games are kept.", ["simulation", "playoffs", "teams", "trade-validation"], null);
  });
  const lost = useEffectEvent(missing);
  const reported = useRef(false);
  useEffect(() => {
    if (reported.current) return;
    if (query.error instanceof ApiError && query.error.status === 404) {
      reported.current = true;
      lost();
    } else if (job && job.status !== "RUNNING") {
      reported.current = true;
      notify(job);
    }
  }, [job, query.error]);
  async function cancel() {
    await action.perform(async () => {
      await action.api.cancelJob(id);
      setCancelled(true);
      query.retry();
    });
  }
  return <Panel title={job ? "Simulation in progress" : "Resuming simulation"}>
    <div className="panel-pad stack">
      {query.error && <ErrorPanel error={query.error} retry={query.retry} />}
      {action.error && <ErrorPanel error={action.error} />}
      {job ? <>
        <label className="grid gap-2"><span>Running · {job.completedBatches} {job.completedBatches === 1 ? "batch" : "batches"} processed</span>
          <progress className="simulation-progress" />
        </label>
        {job.status === "RUNNING" && <button className="action danger justify-self-start" type="button" disabled={action.busy || cancelled} onClick={() => void cancel()}>
          {cancelled ? "Cancellation requested" : "Cancel after this batch"}
        </button>}
      </> : <p role="status">Checking the last run’s status.</p>}
    </div>
  </Panel>;
}

function JobResult({ job, games, dismiss }: { job: SimulationJob; games: Game[]; dismiss: () => void }) {
  const count = job.completedGames;
  return <Panel title="Simulation result"><div className="panel-pad stack">
    {job.error && <ErrorPanel error={job.error.message} />}
    <p>{words(job.status)} · {count} {count === 1 ? "game" : "games"} committed</p>
    {job.gameIds.length > 0 && <CommittedGames job={job} games={games} />}
    <button className="action justify-self-start" type="button" onClick={dismiss}>Dismiss run</button>
  </div></Panel>;
}

function ReleaseResults({ games, ready }: { games: Game[]; ready: boolean }) {
  const action = useOfficeAction("playoffs");
  const pending = games.filter((game) => game.status === "FINAL" && !game.revealed);
  return <Panel title="Postseason release">
    <div className="panel-pad stack">
      {action.error && <ErrorPanel error={action.error} />}
      {pending.length ? <>
        <p className="text-muted">{pending.length} {pending.length === 1 ? "game awaits" : "games await"} release.</p>
        <ul className="divide-y divide-line">{pending.map((game) => <li key={game.id} className="cluster min-h-11">
          <span>Day {game.day}</span><TeamLink abbr={game.awayTeam} /><strong>{game.awayScore}–{game.homeScore}</strong><TeamLink abbr={game.homeTeam} />
        </li>)}</ul>
        <button type="button" className="action primary justify-self-start" disabled={!ready || action.busy} onClick={() => void action.run(
          () => action.api.revealGames(pending.map(({ id }) => id)), "Postseason results revealed.", {
            title: "Reveal postseason results?", detail: "These finals will appear on the projector and delegate site.", label: "Reveal results",
          },
        )}>Reveal {pending.length} {pending.length === 1 ? "game" : "games"}</button>
      </> : <Empty>Completed postseason games appear here until released.</Empty>}
    </div>
  </Panel>;
}

const noGames: Game[] = [];

export function SimulatePage() {
  const office = useOffice();
  const overview = useOfficeQuery("sim-overview", office.api.overview, 15_000, "overview");
  const [result, setResult] = useState<SimulationJob>();
  const [missing, setMissing] = useState(false);
  const status = overview.data?.status;
  const post = Boolean(status && isPostseason(status.phase));
  const postJob = result ?? office.receipt?.job;
  const needGames = post || postseason.some(([mode]) => mode === postJob?.mode);
  const playoffs = useOfficeQuery(`office-playoffs:${status?.seasonYear}:${needGames}`, (signal) =>
    needGames ? office.api.playoffs(signal) : Promise.resolve(null), needGames ? 5000 : 0, "playoffs");
  const games = playoffs.data?.games ?? noGames;
  return <>
    <PageTitle title="Simulate" detail="Preview batches, record a snapshot and release postseason results." />
    {missing && <div className="panel panel-pad stack" role="status">
      <p>The last simulation job is no longer available. Check the audit log for committed changes.</p>
      <Link className="action justify-self-start" to="/office/audit">View audit log</Link>
    </div>}
    {needGames && playoffs.error && <ErrorPanel error={playoffs.error} retry={playoffs.retry} />}
    <OfficeQueryView query={overview}>{({ status }) => post || status.phase === "REGULAR_SEASON" ?
      <SimulationControls key={`${status.seasonYear}:${status.phase}`} status={status} games={games} gamesReady={!post || Boolean(playoffs.data && !playoffs.error)} onStart={(job) => {
        setMissing(false);
        setResult(undefined);
        office.track(job);
      }} /> : <Panel title="Simulation controls"><Empty>Simulation controls open when the league reaches the regular season or playoffs.</Empty></Panel>}</OfficeQueryView>
    {post && playoffs.data && <ReleaseResults games={games.filter((game) => game.stage === status?.phase)} ready={!playoffs.error} />}
    {office.receipt && <JobProgress key={office.receipt.id} id={office.receipt.id} initial={office.receipt.job} finish={(job) => {
      office.track(null);
      setResult(job);
    }} missing={() => {
      office.track(null);
      setMissing(true);
    }} />}
    {result && <JobResult job={result} games={games} dismiss={() => setResult(undefined)} />}
  </>;
}
