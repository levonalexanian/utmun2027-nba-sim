import { ApiError, isRecord } from "../api/transport";
import { useOverview } from "./office-shell";
import { Link } from "react-router";
import { phaseOrder, type Status } from "../api/types";
import { seasonLabel, words } from "../ui/format";
import { OfficeQueryView } from "./query-view";
import { ErrorPanel, PageTitle, Panel } from "../ui/ui";
import { AuditRows } from "./audit";
import { useOfficeAction } from "./context";

function PhaseControl({
  status,
  disabled,
}: {
  status: Status;
  disabled: boolean;
}) {
  const action = useOfficeAction();
  const details =
    action.error instanceof ApiError ? action.error.details : undefined;
  const blocked =
    isRecord(details) && Array.isArray(details.teams)
      ? details.teams.filter(
          (team): team is string =>
            typeof team === "string" && /^[A-Z]{2,3}$/.test(team),
        )
      : [];
  const phases = phaseOrder.filter((phase) =>
    status.seasonYear === 2026
      ? !["OFFSEASON", "DRAFT_LOTTERY", "FREE_AGENCY"].includes(phase)
      : phase !== "EXPANSION_DRAFT",
  );
  const next = phases[phases.indexOf(status.phase) + 1];
  const transition = next
    ? words(next)
    : status.seasonYear < 2028
      ? `${seasonLabel(status.seasonYear + 1)} offseason`
      : null;
  return (
    <Panel
      title="Season phase"
      actions={
        <span className="eyebrow">
          {seasonLabel(status.seasonYear)} · Day {status.simDay}
        </span>
      }
    >
      <div className="panel-pad stack">
        <ol className="phase-stepper">
          {phases.map((phase) => (
            <li
              key={phase}
              aria-current={phase === status.phase ? "step" : undefined}
            >
              {words(phase)}
            </li>
          ))}
        </ol>
        {action.error && (
          <ErrorPanel
            error={
              blocked.length
                ? `${action.error.message} Review ${blocked.join(", ")}.`
                : action.error
            }
          />
        )}
        {transition ? (
          <div className="cluster">
            <button
              className="action primary justify-self-start"
              type="button"
              disabled={action.busy || disabled}
              aria-describedby="next-phase"
              onClick={() =>
                void action.run(
                  () =>
                    action.api.phase({
                      confirmation: "ADVANCE",
                      expectedPhase: status.phase,
                      expectedSeasonYear: status.seasonYear,
                    }),
                  "Season phase advanced.",
                  {
                    title: `Advance to ${transition}?`,
                    phrase: "ADVANCE",
                    label: "Advance phase",
                    detail:
                      "The league server checks that picks, games and reveals required for this phase are complete.",
                  },
                  "all",
                )
              }
            >
              Advance phase
            </button>
            <span id="next-phase" className="text-muted">
              Next · {transition}
            </span>
          </div>
        ) : (
          <p>The conference seasons are complete.</p>
        )}
      </div>
    </Panel>
  );
}

export function Dashboard() {
  const query = useOverview();
  return (
    <>
      <PageTitle title="Dashboard" />
      <OfficeQueryView query={query}>
        {({ status, pendingTrades, pendingBids, lastSimulation, audit }) => (
          <>
            <PhaseControl
              key={`${String(status.seasonYear)}:${status.phase}`}
              status={status}
              disabled={query.refreshing || Boolean(query.error)}
            />
            <div className="office-metrics">
              <Link className="panel panel-pad" to="/office/trades">
                <p className="eyebrow">Pending trades</p>
                <strong className="display text-[48px]">{pendingTrades}</strong>
              </Link>
              <Link className="panel panel-pad" to="/office/free-agency">
                <p className="eyebrow">Pending bids</p>
                <strong className="display text-[48px]">{pendingBids}</strong>
              </Link>
              <Link className="panel panel-pad" to="/office/simulate">
                <p className="eyebrow">Last simulation</p>
                <p className="mt-2">
                  {lastSimulation?.summary ??
                    "No simulation runs in this season."}
                </p>
              </Link>
            </div>
            <Panel
              title="Recent audit entries"
              actions={
                <Link className="action" to="/office/audit">
                  Full audit log
                </Link>
              }
            >
              <AuditRows entries={audit} />
            </Panel>
          </>
        )}
      </OfficeQueryView>
    </>
  );
}
