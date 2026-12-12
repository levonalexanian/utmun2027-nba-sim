import { useOverview } from "./office-shell";
import { useState, type SubmitEvent, type ReactNode } from "react";
import { ApiError } from "../api/transport";
import { api } from "../api/client";
import { defensiveFocuses, developmentPlans, staffRoles } from "../api/types";
import type {
  Contract,
  ContractPatch,
  Rotation,
  Staff,
  Status,
  Tactics,
  TeamDetail,
} from "../api/types";
import { CapMeter } from "../public/components";
import { words } from "../ui/format";
import { OfficeQueryView } from "./query-view";
import { Empty, ErrorPanel, PageTitle, Panel, ScrollRegion } from "../ui/ui";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";
import { OfficeTeamSelect, submitAsync } from "./fields";

const rosterPhases: Status["phase"][] = [
  "OFFSEASON",
  "FREE_AGENCY",
  "DRAFT",
  "REGULAR_SEASON",
];

async function saveTeam<T>(
  action: ReturnType<typeof useOfficeAction>,
  write: () => Promise<T>,
) {
  try {
    return await write();
  } catch (error) {
    if (error instanceof ApiError && error.status === 409)
      action.refresh(["teams", "contracts"]);
    throw error;
  }
}

function TeamTool({
  title,
  empty,
  children,
}: {
  title: string;
  empty: string;
  children: (team: TeamDetail) => ReactNode;
}) {
  const [team, setTeam] = useState("");
  const { busy } = useOffice();
  const overview = useOverview();
  const query = useOfficeQuery(
    `office-team:${String(overview.data?.status.seasonYear ?? "idle")}:${team}`,
    (signal) => (team ? api.team(team, signal) : Promise.resolve(null)),
    0,
    "teams",
  );
  return (
    <>
      <PageTitle
        title={title}
        actions={
          <fieldset disabled={busy}>
            <OfficeTeamSelect
              value={team}
              onChange={setTeam}
              all="Choose a team"
            />
          </fieldset>
        }
      />
      <OfficeQueryView query={overview}>
        {() => (
          <OfficeQueryView query={query}>
            {(data) =>
              data ? (
                <fieldset
                  className="stack min-w-0"
                  disabled={
                    query.refreshing ||
                    overview.refreshing ||
                    Boolean(query.error ?? overview.error)
                  }
                >
                  {children(data)}
                </fieldset>
              ) : (
                <Panel>
                  <Empty>{empty}</Empty>
                </Panel>
              )
            }
          </OfficeQueryView>
        )}
      </OfficeQueryView>
    </>
  );
}

function RosterEditor({
  team,
  cap,
  roster,
  status,
}: TeamDetail & { status: Status }) {
  const action = useOfficeAction("teams");
  const [edits, setEdits] = useState<Record<string, Partial<Rotation>>>({});
  const [selected, setSelected] = useState("");
  const active = roster.find((item) => item.slug === selected);
  const canRotate =
    rosterPhases.includes(status.phase) ||
    status.phase === "PLAY_IN" ||
    status.phase === "PLAYOFFS";
  const rows = roster.map((player) => ({
    player,
    rotation: {
      playerSlug: player.slug,
      rotationOrder: player.rotationOrder,
      isStarter: player.isStarter,
      targetMinutes: player.targetMinutes,
      ...edits[player.slug],
    },
  }));
  const starters = rows.filter(({ rotation }) => rotation.isStarter).length;
  const minutes = rows.reduce(
    (total, { rotation }) => total + (rotation.targetMinutes ?? 0),
    0,
  );
  const orderCounts = new Map<number, number>();
  for (const { rotation } of rows) {
    const order = rotation.rotationOrder;
    if (order !== null)
      orderCounts.set(order, (orderCounts.get(order) ?? 0) + 1);
  }
  const duplicates = [...orderCounts]
    .filter(([, count]) => count > 1)
    .map(([order]) => order)
    .sort((a, b) => a - b);
  const { maxStarters, regulationMinutes } = cap;
  const totalMinutes = maxStarters * regulationMinutes;
  const valid =
    starters <= maxStarters && minutes <= totalMinutes && !duplicates.length;
  const changed = rows.some(
    ({ player, rotation }) =>
      player.rotationOrder !== rotation.rotationOrder ||
      player.isStarter !== rotation.isStarter ||
      player.targetMinutes !== rotation.targetMinutes,
  );
  function update(slug: string, values: Partial<Rotation>) {
    setEdits((old) => ({ ...old, [slug]: { ...old[slug], ...values } }));
  }
  async function save(event: SubmitEvent<HTMLFormElement>) {
    event.preventDefault();
    if (action.busy || !canRotate || !valid || !changed) return;
    if (
      await action.run(
        () =>
          saveTeam(action, () =>
            action.api.rotation(
              team.abbreviation,
              rows.map(({ rotation }) => rotation),
              roster,
            ),
          ),
        "Rotation saved.",
        {
          title: "Save rotation?",
          label: "Save rotation",
        },
      )
    )
      setEdits({});
  }
  return (
    <>
      <Panel title={team.name}>
        <div className="panel-pad">
          <CapMeter cap={cap} abbr={team.abbreviation} />
        </div>
      </Panel>
      {action.error && <ErrorPanel error={action.error} />}
      <Panel title="Rotation">
        {rows.length > 0 ? (
          <form
            onSubmit={(event) => {
              void save(event);
            }}
          >
            <fieldset className="min-w-0" disabled={!canRotate || action.busy}>
              <ScrollRegion className="table-scroll" label="Roster rotation">
                <table className="stats-table">
                  <caption className="sr-only">Edit roster rotation</caption>
                  <thead>
                    <tr>
                      <th scope="col" className="pinned">
                        Player
                      </th>
                      <th scope="col">Position</th>
                      <th scope="col">Order</th>
                      <th scope="col">Starter</th>
                      <th scope="col">Target minutes</th>
                    </tr>
                  </thead>
                  <tbody>
                    {rows.map(({ player, rotation }) => (
                      <tr key={player.slug}>
                        <th scope="row" className="pinned">
                          {player.name}
                          {player.injured && (
                            <span className="badge ml-2">Injured</span>
                          )}
                        </th>
                        <td>{player.position}</td>
                        <td>
                          <input
                            className="field rotation-field min-w-24 max-w-24"
                            type="number"
                            min="1"
                            max={cap.rosterMax}
                            value={rotation.rotationOrder ?? ""}
                            aria-label={`${player.name} rotation order`}
                            aria-invalid={
                              rotation.rotationOrder !== null &&
                              duplicates.includes(rotation.rotationOrder)
                            }
                            onChange={(event) => {
                              update(player.slug, {
                                rotationOrder: event.target.value
                                  ? event.target.valueAsNumber
                                  : null,
                              });
                            }}
                          />
                        </td>
                        <td>
                          <label className="rotation-starter flex w-11 items-center justify-center">
                            <input
                              type="checkbox"
                              className="accent-accent"
                              checked={rotation.isStarter}
                              aria-label={`${player.name} starter`}
                              onChange={(event) => {
                                update(player.slug, {
                                  isStarter: event.target.checked,
                                });
                              }}
                            />
                          </label>
                        </td>
                        <td>
                          <input
                            className="field rotation-field min-w-24 max-w-24"
                            type="number"
                            min="0"
                            max={regulationMinutes}
                            value={rotation.targetMinutes ?? ""}
                            aria-label={`${player.name} target minutes`}
                            onChange={(event) => {
                              update(player.slug, {
                                targetMinutes: event.target.value
                                  ? event.target.valueAsNumber
                                  : null,
                              });
                            }}
                          />
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </ScrollRegion>
              <div className="panel-pad stack">
                <p className={valid ? "text-muted" : "text-loss"} role="status">
                  {starters}/{maxStarters} starters · {minutes}/{totalMinutes}{" "}
                  assigned minutes
                  {duplicates.length > 0 &&
                    ` · Duplicate orders ${duplicates.join(", ")}`}
                </p>
                {roster.some(({ injured }) => injured) && (
                  <p className="text-muted">
                    Reserves cover injured starters until they return.
                  </p>
                )}
                {canRotate && (
                  <button
                    className="action primary justify-self-start"
                    type="submit"
                    disabled={!valid || !changed}
                  >
                    Save rotation
                  </button>
                )}
              </div>
            </fieldset>
            {!canRotate && (
              <p className="panel-pad text-muted">
                Rotation changes are closed in{" "}
                {words(status.phase).toLowerCase()}.
              </p>
            )}
          </form>
        ) : (
          <Empty>This team has no players under contract.</Empty>
        )}
      </Panel>
      <Panel title="Contract & roster moves">
        <div className="panel-pad stack">
          <label className="form-label">
            Player
            <select
              className="field"
              disabled={action.busy}
              value={selected}
              onChange={(event) => {
                setSelected(event.target.value);
              }}
            >
              <option value="">Choose a player</option>
              {roster.map((item) => (
                <option key={item.slug} value={item.slug}>
                  {item.name}
                </option>
              ))}
            </select>
          </label>
          {active && (
            <ContractEditor
              key={active.slug}
              player={active}
              fromTeam={team.abbreviation}
              league={status}
              onRelease={() => {
                setSelected("");
              }}
            />
          )}
        </div>
      </Panel>
    </>
  );
}

function ContractEditor({
  player,
  fromTeam,
  league,
  onRelease,
}: {
  player: TeamDetail["roster"][number];
  fromTeam: string;
  league: Status;
  onRelease: () => void;
}) {
  const action = useOfficeAction(
    "teams",
    "contracts",
    "free-agency",
    "trade-validation",
  );
  const current = useOfficeQuery(
    `office-contract:${String(league.seasonYear)}:${player.slug}`,
    (signal) => api.player(player.slug, signal),
    0,
    "contracts",
  );
  const settings = useOfficeQuery(
    `contract-settings:${String(league.seasonYear)}`,
    action.api.settings,
    0,
    "settings",
  );
  const [salary, setSalary] = useState<string>();
  const [status, setStatus] = useState<Contract["status"]>();
  const [end, setEnd] = useState<string>();
  const [reason, setReason] = useState("");
  const [publicReason, setPublicReason] = useState("");
  const [destination, setDestination] = useState("");
  const canAmend = rosterPhases.includes(league.phase);
  const canMove =
    canAmend &&
    !(league.phase === "REGULAR_SEASON" && league.tradeDeadlinePassed);
  const tooLong = textSize(reason.trim()) > 1000;
  const publicTooLong = textSize(publicReason.trim()) > 1000;
  const ready = !action.busy && !current.refreshing && !current.error;
  const canAct = ready && Boolean(reason.trim()) && !tooLong;
  async function ensureTeam() {
    const latest = await api.player(player.slug);
    if (latest.player.team !== fromTeam)
      throw new Error(
        `${player.name} has moved. Reopen the player from the current roster.`,
      );
  }
  return (
    <OfficeQueryView query={current}>
      {({ contract }) => {
        const initialSalary = contract?.salaryCost ?? player.openingSalaryCost;
        const initialStatus = contract?.status ?? "ACTIVE";
        const initialEnd = contract?.endSeasonYear ?? null;
        const editedEnd =
          end === undefined ? initialEnd : end ? Number(end) : null;
        const finalStatus = status ?? initialStatus;
        const patch: ContractPatch = { fromTeam, reason: reason.trim() };
        if (salary !== undefined && Number(salary) !== initialSalary)
          patch.salaryCost = Number(salary);
        if (status !== undefined && status !== initialStatus)
          patch.status = status;
        if (end !== undefined && editedEnd !== initialEnd)
          patch.endSeasonYear = editedEnd;
        const minimumYear = Math.max(
          league.seasonYear,
          contract?.startSeasonYear ?? league.seasonYear,
        );
        const requiresEnd = finalStatus === "EXPIRING" && editedEnd === null;
        const amend =
          canAmend && canAct && !requiresEnd && Object.keys(patch).length > 2;
        async function releasePlayer() {
          if (
            await action.run(
              () =>
                saveTeam(action, async () => {
                  await ensureTeam();
                  return action.api.release(
                    player.slug,
                    reason.trim(),
                    fromTeam,
                  );
                }),
              "Player released to free agency.",
              {
                title: `Release ${player.name}?`,
                detail:
                  "The player will leave the roster and enter the free-agent pool.",
                label: "Release player",
                danger: true,
              },
            )
          )
            onRelease();
        }
        async function correctAssignment() {
          if (
            await action.run(
              () =>
                action.api.correctRoster(destination, {
                  playerSlug: player.slug,
                  fromTeam,
                  reason: publicReason.trim(),
                }),
              "Roster assignment corrected.",
              {
                title: `Move ${player.name} to ${destination}?`,
                detail:
                  "The contract moves with the player. Delegates will see this transaction.",
                content: (
                  <p className="free-text">
                    {player.name} moved from {fromTeam} to {destination}.{" "}
                    {publicReason.trim()}
                  </p>
                ),
                label: "Correct assignment",
              },
            )
          )
            onRelease();
        }
        return (
          <form
            onSubmit={submitAsync(async (event) => {
              event.preventDefault();
              if (!amend) return;
              if (
                await action.run(
                  () =>
                    saveTeam(action, async () => {
                      await ensureTeam();
                      return action.api.contract(player.slug, patch);
                    }),
                  "Contract amended.",
                  {
                    title: `Amend ${player.name}’s contract?`,
                    label: "Amend contract",
                  },
                )
              ) {
                setReason("");
                setSalary(undefined);
                setStatus(undefined);
                setEnd(undefined);
              }
            })}
          >
            <fieldset
              className="grid gap-3"
              disabled={
                action.busy || current.refreshing || Boolean(current.error)
              }
            >
              {action.error && <ErrorPanel error={action.error} />}
              <fieldset className="office-form-grid" disabled={!canAmend}>
                <label className="form-label">
                  Salary cost
                  <input
                    className="field"
                    type="number"
                    min={1}
                    max={
                      settings.data &&
                      Math.max(initialSalary, settings.data.maxIndividualSalary)
                    }
                    required
                    value={salary ?? initialSalary}
                    onChange={(event) => {
                      setSalary(event.target.value);
                    }}
                  />
                </label>
                <label className="form-label">
                  Status
                  <select
                    className="field"
                    value={finalStatus}
                    onChange={(event) => {
                      setStatus(event.target.value as Contract["status"]);
                    }}
                  >
                    <option value="ACTIVE">Active</option>
                    <option value="EXPIRING">Expiring</option>
                  </select>
                </label>
                <label className="form-label">
                  Final season
                  <input
                    className="field"
                    type="number"
                    min={
                      patch.endSeasonYear === undefined
                        ? undefined
                        : minimumYear
                    }
                    max={9999}
                    value={end ?? initialEnd ?? ""}
                    onChange={(event) => {
                      setEnd(event.target.value);
                    }}
                  />
                </label>
              </fieldset>
              {requiresEnd && (
                <p className="text-loss" role="alert">
                  Expiring contracts require a final season.
                </p>
              )}
              {(canAmend || canMove) && (
                <label className="form-label">
                  Private reason
                  <input
                    className="field"
                    aria-invalid={tooLong}
                    required
                    value={reason}
                    onChange={(event) => {
                      setReason(event.target.value);
                    }}
                  />
                </label>
              )}
              {tooLong && (
                <p role="alert" className="text-loss">
                  Private reasons are limited to 1,000 bytes.
                </p>
              )}
              {!canAmend && (
                <p className="text-muted">
                  Contract amendments are closed in{" "}
                  {words(league.phase).toLowerCase()}.
                </p>
              )}
              <div className="cluster">
                {canAmend && (
                  <button
                    className="action primary"
                    type="submit"
                    disabled={!amend}
                  >
                    Amend contract
                  </button>
                )}
                {canMove && (
                  <button
                    className="action danger"
                    type="button"
                    disabled={!canAct}
                    onClick={() => {
                      void releasePlayer();
                    }}
                  >
                    Release player
                  </button>
                )}
              </div>
              {canMove ? (
                <div className="cluster items-end border-t border-line pt-3">
                  <OfficeTeamSelect
                    filter={(team) => team !== fromTeam}
                    value={destination}
                    onChange={setDestination}
                    label="Correct assignment to"
                    all="Choose destination"
                  />
                  <label className="form-label">
                    Public correction reason
                    <input
                      className="field"
                      aria-invalid={publicTooLong}
                      value={publicReason}
                      onChange={(event) => {
                        setPublicReason(event.target.value);
                      }}
                    />
                  </label>
                  {publicTooLong && (
                    <p role="alert" className="text-loss">
                      Public reasons are limited to 1,000 bytes.
                    </p>
                  )}
                  <button
                    className="action"
                    type="button"
                    disabled={
                      !ready ||
                      !publicReason.trim() ||
                      publicTooLong ||
                      !destination
                    }
                    onClick={() => {
                      void correctAssignment();
                    }}
                  >
                    Correct assignment
                  </button>
                </div>
              ) : (
                <p className="text-muted">
                  {canAmend
                    ? "The trade deadline has closed roster moves."
                    : "Roster moves are closed in this phase."}
                </p>
              )}
            </fieldset>
          </form>
        );
      }}
    </OfficeQueryView>
  );
}

export function RostersPage() {
  const overview = useOverview();
  return (
    <TeamTool title="Rosters" empty="Select a team to edit its roster.">
      {(data) =>
        overview.data && (
          <RosterEditor
            key={`${data.team.abbreviation}:${String(overview.data.status.seasonYear)}`}
            {...data}
            status={overview.data.status}
          />
        )
      }
    </TeamTool>
  );
}

const defaultTactics: Tactics = {
  pace: 0,
  threePointEmphasis: 0,
  defensiveFocus: "BALANCED",
  loadManagement: 0,
  developmentPlan: "BALANCED",
  notes: null,
};
const numericFields = [
  ["Pace", "pace", -2],
  ["3-point emphasis", "threePointEmphasis", -2],
  ["Load management", "loadManagement", 0],
] as const;
const tacticOptions = [
  ["Defensive focus", "defensiveFocus", defensiveFocuses],
  ["Development plan", "developmentPlan", developmentPlans],
] as const;
const textSize = (value: string | null) =>
  new TextEncoder().encode(value ?? "").length;
function optionalText(value: string | null) {
  const trimmed = value?.trim();
  if (!trimmed) return null;
  return trimmed;
}

function TacticsEditor({
  abbr,
  initial,
}: {
  abbr: string;
  initial: Tactics | null;
}) {
  const [edits, setEdits] = useState<Partial<Tactics>>({});
  const form = { ...(initial ?? defaultTactics), ...edits };
  const request = { ...form, notes: optionalText(form.notes) };
  const action = useOfficeAction("teams");
  const dirty =
    !initial ||
    (Object.keys(request) as (keyof Tactics)[]).some(
      (key) => initial[key] !== request[key],
    );
  const tooLong = textSize(request.notes) > 1000;
  function update<K extends keyof Tactics>(key: K, value: Tactics[K]) {
    setEdits((old) => ({ ...old, [key]: value }));
  }
  return (
    <Panel title="Tactics">
      <form
        className="panel-pad"
        onSubmit={submitAsync(async (event) => {
          event.preventDefault();
          if (!dirty || tooLong || action.busy) return;
          if (
            await action.run(
              () =>
                saveTeam(action, () =>
                  action.api.tactics(abbr, request, initial),
                ),
              "Tactics saved.",
              {
                title: `Apply ${abbr} tactics?`,
                detail: "Tactics notes are public on the team page.",
                label: "Apply tactics",
              },
            )
          )
            setEdits({});
        })}
      >
        <fieldset className="stack" disabled={action.busy}>
          {action.error && <ErrorPanel error={action.error} />}
          <div className="office-form-grid">
            {numericFields.map(([label, key, min]) => (
              <label key={key} className="form-label">
                {label}
                <input
                  className="field"
                  type="number"
                  required
                  min={min}
                  max={2}
                  value={Number.isNaN(form[key]) ? "" : form[key]}
                  onChange={(event) => {
                    update(key, event.target.valueAsNumber);
                  }}
                />
              </label>
            ))}
            {tacticOptions.map(([label, key, values]) => (
              <label key={key} className="form-label">
                {label}
                <select
                  className="field"
                  value={form[key]}
                  onChange={(event) => {
                    const value = values.find(
                      (option) => option === event.target.value,
                    );
                    if (value) update(key, value);
                  }}
                >
                  {values.map((value) => (
                    <option key={value} value={value}>
                      {words(value)}
                    </option>
                  ))}
                </select>
              </label>
            ))}
          </div>
          <label className="form-label">
            Tactics notes
            <textarea
              className="field"
              aria-invalid={tooLong}
              maxLength={1000}
              value={form.notes ?? ""}
              onChange={(event) => {
                update("notes", event.target.value);
              }}
            />
          </label>
          {tooLong && (
            <p className="text-loss" role="alert">
              Tactics notes are limited to 1,000 bytes.
            </p>
          )}
          <button
            className="action primary justify-self-start"
            type="submit"
            disabled={!dirty || tooLong}
          >
            Save tactics
          </button>
        </fieldset>
      </form>
    </Panel>
  );
}

function StaffEditor({
  abbr,
  role,
  initial,
}: {
  abbr: string;
  role: (typeof staffRoles)[number];
  initial: Staff | undefined;
}) {
  const [edits, setEdits] = useState<Partial<Staff>>({});
  const form = {
    role,
    name: null,
    quality: 5,
    plan: null,
    ...initial,
    ...edits,
  };
  const request = {
    ...form,
    name: optionalText(form.name),
    plan: optionalText(form.plan),
  };
  const action = useOfficeAction("teams");
  const dirty =
    initial?.name !== request.name ||
    initial.quality !== request.quality ||
    initial.plan !== request.plan;
  const nameTooLong = textSize(request.name) > 100;
  const planTooLong = textSize(request.plan) > 1000;
  return (
    <Panel title={words(role)}>
      <form
        className="panel-pad"
        onSubmit={submitAsync(async (event) => {
          event.preventDefault();
          if (!dirty || nameTooLong || planTooLong || action.busy) return;
          if (
            await action.run(
              () =>
                saveTeam(action, () =>
                  action.api.staff(abbr, request, initial ?? null),
                ),
              "Staff assignment saved.",
              {
                title: `Apply ${abbr} · ${words(role)} assignment?`,
                detail: "The name and plan are public on the team page.",
                label: "Apply staff",
              },
            )
          )
            setEdits({});
        })}
      >
        <fieldset className="stack" disabled={action.busy}>
          <legend className="sr-only">
            {abbr} · {words(role)}
          </legend>
          {action.error && <ErrorPanel error={action.error} />}
          <div className="office-form-grid">
            <label className="form-label">
              Staff name
              <input
                className="field"
                aria-invalid={nameTooLong}
                maxLength={100}
                value={form.name ?? ""}
                onChange={(event) => {
                  setEdits({ ...edits, name: event.target.value });
                }}
              />
            </label>
            <label className="form-label">
              Quality
              <input
                className="field"
                type="number"
                min={0}
                max={10}
                required
                value={Number.isNaN(form.quality) ? "" : form.quality}
                onChange={(event) => {
                  setEdits({ ...edits, quality: event.target.valueAsNumber });
                }}
              />
            </label>
          </div>
          <label className="form-label">
            Plan (public)
            <textarea
              className="field"
              aria-invalid={planTooLong}
              maxLength={1000}
              value={form.plan ?? ""}
              onChange={(event) => {
                setEdits({ ...edits, plan: event.target.value });
              }}
            />
          </label>
          {(nameTooLong || planTooLong) && (
            <p className="text-loss" role="alert">
              Staff names are limited to 100 bytes and plans to 1,000 bytes.
            </p>
          )}
          <button
            className="action justify-self-start"
            type="submit"
            disabled={!dirty || nameTooLong || planTooLong}
            aria-label={`Save staff · ${abbr} ${words(role)}`}
          >
            Save staff
          </button>
        </fieldset>
      </form>
    </Panel>
  );
}

export function TacticsPage() {
  return (
    <TeamTool
      title="Tactics & staff"
      empty="Select a team to edit its tactics and staff."
    >
      {({ team, tactics, staff }) => {
        const byRole = new Map(staff.map((member) => [member.role, member]));
        return (
          <>
            <TacticsEditor
              key={team.abbreviation}
              abbr={team.abbreviation}
              initial={tactics}
            />
            {staffRoles.map((role) => (
              <StaffEditor
                key={`${team.abbreviation}:${role}`}
                abbr={team.abbreviation}
                role={role}
                initial={byRole.get(role)}
              />
            ))}
          </>
        );
      }}
    </TeamTool>
  );
}
