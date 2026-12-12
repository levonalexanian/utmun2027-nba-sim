import { useOverview } from "./office-shell";
import { useState } from "react";
import { ApiError } from "../api/transport";
import { Link } from "react-router";
import type {
  Game,
  SimulationJob,
  SimulationMode,
  SimulationPreview,
  Status,
} from "../api/types";
import { words } from "../ui/format";
import { OfficeQueryView } from "./query-view";
import { Empty, ErrorPanel, PageTitle, Panel } from "../ui/ui";
import { TeamLink } from "../public/components";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";

const regular: [SimulationMode, string][] = [
  ["DAY", "Day"],
  ["WEEK", "Week"],
  ["TO_DEADLINE", "To deadline"],
  ["TO_END_OF_SEASON", "To end of season"],
];
const postseason: [SimulationMode, string][] = [
  ["NEXT_GAME", "Next game"],
  ["FINISH_SERIES", "Finish series"],
  ["FINISH_ROUND", "Finish round"],
  ["FINISH_PLAYOFFS", "Finish playoffs"],
];
const isPostseason = (phase: Status["phase"]) =>
  phase === "PLAY_IN" || phase === "PLAYOFFS";

function describePreview(preview: SimulationPreview) {
  const { gameCount, fromDay, toDay, upperBound } = preview;
  if (gameCount === 0)
    return `Advances the calendar through day ${String(toDay)}. No games are scheduled in this span.`;
  const games = `${String(gameCount)} ${gameCount === 1 ? "game" : "games"}`;
  if (upperBound)
    return `Simulates ${games} at most, from day ${String(fromDay)} through at most day ${String(toDay)}.`;
  return `Simulates ${games}, days ${String(fromDay)}–${String(toDay)}.`;
}

function SimulationControls({
  status,
  games,
  gamesReady,
  onStart,
}: {
  status: Status;
  games: Game[];
  gamesReady: boolean;
  onStart: (job: SimulationJob) => void;
}) {
  const post = isPostseason(status.phase);
  const modes =
    status.phase === "PLAY_IN"
      ? postseason.filter(
          ([mode]) => mode === "NEXT_GAME" || mode === "FINISH_ROUND",
        )
      : post
        ? postseason
        : regular;
  const [mode, setMode] = useState<SimulationMode>(post ? "NEXT_GAME" : "DAY");
  const [seriesId, setSeriesId] = useState<number>();
  const action = useOfficeAction();
  const scheduled = games.filter(
    (game) => game.status === "SCHEDULED" && game.stage === status.phase,
  );
  const series = new Map(
    scheduled.flatMap((game) =>
      game.seriesId === null
        ? []
        : [[game.seriesId, `${game.awayTeam} / ${game.homeTeam}`] as const],
    ),
  );
  const target = mode === "FINISH_SERIES" ? seriesId : undefined;
  const unavailable = target !== undefined && !series.has(target);
  const next = scheduled[0];
  const matchup =
    mode === "FINISH_SERIES"
      ? series.get(target ?? next?.seriesId ?? -1)
      : mode === "NEXT_GAME" && next
        ? `${next.awayTeam} at ${next.homeTeam}`
        : undefined;
  const exhausted = post ? !scheduled.length : status.tradeDeadlinePassed;
  const canPreview = gamesReady && !unavailable && !exhausted;
  const scheduleKey = post
    ? scheduled.map((game) => game.id).join(",")
    : status.simDay;
  const preview = useOfficeQuery(
    `sim-preview:${String(status.seasonYear)}:${mode}:${String(scheduleKey)}:${String(target ?? "next")}:${String(canPreview)}`,
    (signal) =>
      canPreview
        ? action.api.simulatePreview(mode, signal, target)
        : Promise.resolve(null),
    0,
    "simulation",
  );
  const single = mode === "DAY" || mode === "NEXT_GAME";
  const finish =
    mode === "TO_END_OF_SEASON" ||
    mode === "TO_DEADLINE" ||
    mode === "FINISH_PLAYOFFS";
  const ready = Boolean(
    canPreview &&
    preview.data?.planVersion &&
    !preview.error &&
    !preview.refreshing &&
    !preview.loading &&
    !action.receipt &&
    !action.busy,
  );
  function description(data: SimulationPreview) {
    return (
      describePreview(data) +
      (matchup ? ` Matchup · ${matchup}.` : "") +
      (mode === "TO_DEADLINE"
        ? " The trade deadline ends the regular season."
        : "")
    );
  }
  async function start(data: SimulationPreview) {
    await action.perform(
      async () => {
        try {
          onStart(
            await action.api.simulate({
              mode,
              planVersion: data.planVersion,
              ...(target === undefined ? {} : { seriesId: target }),
              ...(single ? {} : { confirmed: true }),
              ...(finish ? { confirmation: "FINISH" } : {}),
            }),
          );
        } catch (error) {
          if (
            error instanceof ApiError &&
            error.code === "SIMULATION_PLAN_STALE"
          )
            action.refresh(["simulation", "playoffs"]);
          throw error;
        }
      },
      single
        ? undefined
        : {
            title: "Start simulation?",
            detail: `${description(data)} The League Office records a recovery snapshot first.`,
            label: "Simulate",
            phrase: finish ? "FINISH" : undefined,
          },
    );
  }
  if (gamesReady && exhausted)
    return (
      <Panel title="Stage complete">
        <Empty>
          {post &&
          games.some(
            (game) => game.stage === status.phase && !game.revealed,
          ) ? (
            "Release the remaining results before advancing."
          ) : (
            <>
              Advance the phase on the <Link to="/office">Dashboard</Link>.
            </>
          )}
        </Empty>
      </Panel>
    );
  return (
    <Panel title={post ? "Postseason controls" : "Regular season controls"}>
      <div className="panel-pad stack">
        <div className="cluster" role="group" aria-label="Simulation span">
          {modes.map(([value, label]) => (
            <button
              key={value}
              type="button"
              className="action"
              disabled={action.busy}
              aria-pressed={mode === value}
              onClick={() => {
                setMode(value);
              }}
            >
              {label}
            </button>
          ))}
        </div>
        {mode === "FINISH_SERIES" && series.size > 0 && (
          <label className="form-label max-w-72">
            Series
            <select
              className="field"
              disabled={action.busy}
              value={unavailable ? "missing" : (target ?? "")}
              onChange={(event) => {
                setSeriesId(Number(event.target.value) || undefined);
              }}
            >
              {unavailable && (
                <option disabled value="missing">
                  Series ended · choose again
                </option>
              )}
              <option value="">Next scheduled series</option>
              {[...series].map(([id, label]) => (
                <option value={id} key={id}>
                  {label}
                </option>
              ))}
            </select>
          </label>
        )}
        {unavailable && gamesReady && (
          <p role="alert">
            The selected series is no longer scheduled. Choose another series.
          </p>
        )}
        <div id="simulation-preview" role="status">
          {canPreview && (
            <OfficeQueryView query={preview} rows={2}>
              {(data) =>
                data && (
                  <div>
                    <p>{description(data)}</p>
                    <p className="text-muted">
                      A recovery snapshot is created before each run.
                    </p>
                  </div>
                )
              }
            </OfficeQueryView>
          )}
        </div>
        {action.error && <ErrorPanel error={action.error} />}
        <button
          className="action primary justify-self-start"
          type="button"
          aria-describedby="simulation-preview"
          disabled={!ready}
          onClick={() => {
            if (ready && preview.data) void start(preview.data);
          }}
        >
          Start simulation
        </button>
      </div>
    </Panel>
  );
}

function CommittedGames({ job, games }: { job: SimulationJob; games: Game[] }) {
  const post = postseason.some(([mode]) => mode === job.mode);
  const gameById = new Map(games.map((game) => [game.id, game]));
  const matchups = new Map(job.matchups?.map((game) => [game.id, game]));
  return (
    <details open={post || job.gameIds.length === 1}>
      <summary className="min-h-11 py-2">
        Committed box scores · {job.gameIds.length}
      </summary>
      <ul className="office-scroll-list divide-y divide-line">
        {job.gameIds.map((id) => {
          const game = gameById.get(id);
          const info = game ?? matchups.get(id);
          const label = info
            ? `Day ${String(info.day)} · ${info.awayTeam} at ${info.homeTeam}`
            : `Game #${String(id)}`;
          return (
            <li key={id} className="cluster min-h-11">
              {!post || game?.revealed ? (
                <Link className="action" to={`/games/${String(id)}`}>
                  {label}
                </Link>
              ) : (
                <>
                  <span>{label}</span>
                  <span className="badge">
                    {game ? "Awaiting release" : "Release status unavailable"}
                  </span>
                </>
              )}
            </li>
          );
        })}
      </ul>
    </details>
  );
}

function JobProgress({ id }: { id: number }) {
  const action = useOfficeAction();
  const { job, error, retry } = action.simulation;
  const [cancelled, setCancelled] = useState(false);
  async function cancel() {
    await action.perform(async () => {
      await action.api.cancelJob(id);
      setCancelled(true);
      retry();
    });
  }
  return (
    <Panel title={job ? "Simulation in progress" : "Resuming simulation"}>
      <div className="panel-pad stack">
        {error && <ErrorPanel error={error} retry={retry} />}
        {action.error && <ErrorPanel error={action.error} />}
        {job ? (
          <>
            <label className="grid gap-2">
              <span>
                Running · {job.completedBatches}{" "}
                {job.completedBatches === 1 ? "batch" : "batches"} processed
              </span>
              {job.upperBound || job.mode === "FINISH_ROUND" ? (
                <>
                  <span className="text-accent" role="status">
                    In progress · up to {job.gameCount} games
                  </span>
                  <progress className="simulation-progress" />
                </>
              ) : (
                <progress
                  className="simulation-progress"
                  value={job.completedBatches}
                  max={job.toDay - job.fromDay + 1}
                />
              )}
            </label>
            {job.status === "RUNNING" && (
              <button
                className="action danger justify-self-start"
                type="button"
                disabled={action.busy || cancelled}
                onClick={() => void cancel()}
              >
                {cancelled
                  ? "Cancellation requested"
                  : "Cancel after this batch"}
              </button>
            )}
          </>
        ) : (
          <p role="status">Checking the last run’s status.</p>
        )}
      </div>
    </Panel>
  );
}

function JobResult({
  job,
  games,
  dismiss,
}: {
  job: SimulationJob;
  games: Game[];
  dismiss: () => void;
}) {
  const count = job.completedGames;
  return (
    <Panel title="Simulation result">
      <div className="panel-pad stack">
        {job.error && <ErrorPanel error={job.error.message} />}
        <p>
          {words(job.status)} · {count} {count === 1 ? "game" : "games"}{" "}
          committed
        </p>
        {job.gameIds.length > 0 && <CommittedGames job={job} games={games} />}
        <button
          className="action justify-self-start"
          type="button"
          onClick={dismiss}
        >
          Dismiss run
        </button>
      </div>
    </Panel>
  );
}

function ReleaseResults({ games, ready }: { games: Game[]; ready: boolean }) {
  const action = useOfficeAction("playoffs", "simulation");
  const pending = games
    .filter((game) => game.status === "FINAL" && !game.revealed)
    .sort((a, b) => a.day - b.day || a.id - b.id);
  const latest = Math.max(
    ...games.filter((game) => game.status === "FINAL").map((game) => game.day),
  );
  function reveal(batch: Game[], label: string) {
    const first = batch[0];
    const last = batch.at(-1);
    if (!first || !last) return null;
    const span =
      first.day === last.day
        ? `day ${String(first.day)}`
        : `days ${String(first.day)}–${String(last.day)}`;
    return (
      <button
        type="button"
        className="action primary"
        disabled={!ready || action.busy || Boolean(action.receipt)}
        onClick={() =>
          void action.run(
            () => action.api.revealGames(batch.map(({ id }) => id)),
            "Postseason results revealed.",
            {
              title: "Reveal postseason results?",
              label: "Reveal results",
              detail: `Publish ${String(batch.length)} ${batch.length === 1 ? "game" : "games"} from ${span} on the projector and delegate site, starting with ${first.awayTeam} at ${first.homeTeam}.`,
            },
          )
        }
      >
        {label}
      </button>
    );
  }
  return (
    <Panel title="Postseason release">
      <div className="panel-pad stack">
        {action.error && <ErrorPanel error={action.error} />}
        {pending.length ? (
          <>
            <p className="text-muted">
              Simulated through day {latest} · {pending.length}{" "}
              {pending.length === 1 ? "game awaits" : "games await"} release.
            </p>
            <ul className="office-scroll-list divide-y divide-line">
              {pending.map((game) => (
                <li key={game.id} className="cluster min-h-11">
                  <span>Day {game.day}</span>
                  <TeamLink abbr={game.awayTeam} />
                  <strong>
                    {game.awayScore}–{game.homeScore}
                  </strong>
                  <TeamLink abbr={game.homeTeam} />
                </li>
              ))}
            </ul>
            <div className="cluster">
              {pending.length > 1 &&
                reveal(pending.slice(0, 1), "Reveal next game")}
              {reveal(
                pending,
                `Reveal ${String(pending.length)} ${pending.length === 1 ? "game" : "games"}`,
              )}
            </div>
          </>
        ) : (
          <Empty>Completed postseason games appear here until released.</Empty>
        )}
      </div>
    </Panel>
  );
}

const noGames: Game[] = [];

export function SimulatePage() {
  const office = useOffice();
  const overview = useOverview();
  const { result, missing, job, dismiss } = office.simulation;
  const status = overview.data?.status;
  const post = Boolean(status && isPostseason(status.phase));
  const postJob = result ?? job;
  const needGames = post || postseason.some(([mode]) => mode === postJob?.mode);
  const playoffs = useOfficeQuery(
    `office-playoffs:${String(status?.seasonYear ?? "idle")}:${String(needGames)}`,
    (signal) =>
      needGames ? office.api.playoffs(signal) : Promise.resolve(null),
    needGames ? 5000 : 0,
    "playoffs",
  );
  const games = playoffs.data?.games ?? noGames;
  const ready =
    !overview.error &&
    !overview.refreshing &&
    (!post ||
      Boolean(
        playoffs.data &&
        playoffs.data.seasonYear === status?.seasonYear &&
        !playoffs.error &&
        !playoffs.refreshing,
      ));
  return (
    <>
      <PageTitle
        title="Simulate"
        detail="Preview batches, record a snapshot and release postseason results."
      />
      {missing && (
        <div className="panel panel-pad stack" role="status">
          <p>
            The last simulation job is no longer available. Check the audit log
            for committed changes.
          </p>
          <Link className="action justify-self-start" to="/office/audit">
            View audit log
          </Link>
        </div>
      )}
      {needGames && playoffs.error && (
        <ErrorPanel error={playoffs.error} retry={playoffs.retry} />
      )}
      <OfficeQueryView query={overview}>
        {({ status }) =>
          post || status.phase === "REGULAR_SEASON" ? (
            <SimulationControls
              key={`${String(status.seasonYear)}:${status.phase}`}
              status={status}
              games={games}
              gamesReady={ready}
              onStart={office.track}
            />
          ) : (
            <Panel title="Simulation controls">
              <Empty>
                Simulation controls open when the league reaches the regular
                season or playoffs.
              </Empty>
            </Panel>
          )
        }
      </OfficeQueryView>
      {post && playoffs.data && (
        <ReleaseResults
          games={games.filter((game) => game.stage === status?.phase)}
          ready={ready}
        />
      )}
      {office.receipt && (
        <JobProgress key={office.receipt.id} id={office.receipt.id} />
      )}
      {result && <JobResult job={result} games={games} dismiss={dismiss} />}
    </>
  );
}
