import { useOverview } from "./office-shell";
import { useEffect, useState, type ReactNode } from "react";
import { createPortal } from "react-dom";
import { tradeBody } from "../api/create-client";
import { api } from "../api/client";
import { ApiError } from "../api/transport";
import type {
  Pick,
  Status,
  Trade,
  TradeAsset,
  TradeRequest,
  TradeValidation,
} from "../api/types";
import { PickDescription } from "../public/components";
import { OfficeQueryView } from "./query-view";
import {
  Empty,
  ErrorPanel,
  PageTitle,
  Panel,
  ScrollRegion,
  TeamChip,
} from "../ui/ui";
import { words } from "../ui/format";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";
import { OfficeTeamSelect } from "./fields";

const newTrade: TradeRequest = {
  participants: [
    { team: "", signed: false },
    { team: "", signed: false },
  ],
  assets: [],
  notes: "",
};

type BuilderAsset = TradeAsset & { pick?: Pick | undefined };

function assetKey(asset: TradeAsset) {
  return asset.playerSlug ?? `pick:${String(asset.pickId)}`;
}

function assetName(asset: BuilderAsset): ReactNode {
  if (asset.playerSlug) return asset.playerName ?? asset.playerSlug;
  if (asset.pick) return <PickDescription pick={asset.pick} />;
  if (asset.pickId && asset.year && asset.round && asset.originalTeam)
    return (
      <PickDescription
        pick={{
          year: asset.year,
          round: asset.round,
          originalTeam: asset.originalTeam,
          pickNumber: asset.pickNumber ?? null,
          protectionNotes: asset.protectionNotes ?? null,
          resolutionNotes: asset.resolutionNotes ?? null,
        }}
      />
    );
  return `Pick asset #${String(asset.pickId)}`;
}

function Signature({
  team,
  signed,
  disabled,
  onChange,
}: {
  team: string;
  signed: boolean;
  disabled: boolean;
  onChange: (signed: boolean) => void;
}) {
  return (
    <label className="flex min-h-11 items-center gap-2">
      <input
        type="checkbox"
        className="accent-accent"
        checked={signed}
        disabled={disabled || !team}
        aria-label={
          team ? `JPD signature recorded for ${team}` : "JPD signature recorded"
        }
        onChange={(event) => {
          onChange(event.target.checked);
        }}
      />{" "}
      JPD signature recorded
    </label>
  );
}

function TradeColumn({
  item,
  position,
  participants,
  assets,
  atLimit,
  disabled,
  onTeam,
  onSign,
  onAsset,
  onRemove,
}: {
  item: TradeRequest["participants"][number];
  position: number;
  participants: TradeRequest["participants"];
  assets: BuilderAsset[];
  atLimit: boolean;
  disabled: boolean;
  onTeam: (team: string) => void;
  onSign: (signed: boolean) => void;
  onAsset: (asset: BuilderAsset, selected: boolean) => void;
  onRemove: (() => void) | undefined;
}) {
  const query = useOfficeQuery(
    `trade-team:${item.team}`,
    (signal) =>
      item.team ? api.team(item.team, signal) : Promise.resolve(null),
    0,
    "teams",
  );
  const destinations = participants
    .filter(({ team }) => team && team !== item.team)
    .map(({ team }) => team);
  function checklist(asset: BuilderAsset, label: ReactNode) {
    const selected = assets.find((item) => assetKey(item) === assetKey(asset));
    return (
      <li className="grid border-t border-line" key={assetKey(asset)}>
        <label className="trade-asset-row">
          <input
            type="checkbox"
            checked={!!selected}
            className="accent-accent"
            disabled={
              disabled || !destinations.length || (atLimit && !selected)
            }
            onChange={(event) => {
              onAsset(asset, event.target.checked);
            }}
          />
          <span>{label}</span>
        </label>
        {selected && destinations.length > 1 && (
          <label className="form-label trade-destination">
            Send {assetName(asset)} to
            <select
              className="field"
              value={selected.toTeam}
              disabled={disabled}
              onChange={(event) => {
                onAsset({ ...selected, toTeam: event.target.value }, true);
              }}
            >
              {destinations.map((team) => (
                <option key={team}>{team}</option>
              ))}
            </select>
          </label>
        )}
      </li>
    );
  }
  return (
    <Panel
      title={item.team || `Team ${String(position + 1)}`}
      actions={
        onRemove && (
          <button
            className="action"
            type="button"
            disabled={disabled}
            onClick={onRemove}
            aria-label={`Remove ${item.team || "Team 3"} and its transfers`}
          >
            Remove team
          </button>
        )
      }
    >
      <fieldset className="panel-pad grid gap-3" disabled={disabled}>
        <OfficeTeamSelect
          filter={(team) =>
            team === item.team ||
            !participants.some((item) => item.team === team)
          }
          value={item.team}
          onChange={onTeam}
          label={`Team ${String(position + 1)}`}
          all="Choose a team"
        />
        <Signature
          team={item.team}
          signed={item.signed}
          disabled={disabled}
          onChange={onSign}
        />
        {!!item.team && (
          <OfficeQueryView query={query} rows={4}>
            {(data) => {
              if (!data) return null;
              const picks = data.picks.filter(
                (pick) =>
                  pick.status === "AVAILABLE" && pick.ownerTeam === item.team,
              );
              const missing = assets.filter((asset) =>
                asset.playerSlug
                  ? !data.roster.some(({ slug }) => slug === asset.playerSlug)
                  : !picks.some(({ id }) => id === asset.pickId),
              );
              return (
                <>
                  {missing.map((asset) => (
                    <div key={assetKey(asset)} className="stack text-loss">
                      <div>
                        Unavailable · {assetName(asset)} → {asset.toTeam}
                      </div>
                      <button
                        type="button"
                        className="action"
                        onClick={() => {
                          onAsset(asset, false);
                        }}
                      >
                        Remove transfer
                      </button>
                    </div>
                  ))}
                  <details open>
                    <summary className="min-h-11 py-2 font-semibold">
                      Roster · {data.roster.length}
                    </summary>
                    <ul className="office-scroll-list">
                      {data.roster.map((player) =>
                        checklist(
                          {
                            fromTeam: item.team,
                            toTeam: destinations[0] ?? "",
                            playerSlug: player.slug,
                            playerName: player.name,
                          },
                          <>
                            {player.name}{" "}
                            <span className="text-muted">
                              {player.salaryCost} cost
                            </span>
                          </>,
                        ),
                      )}
                    </ul>
                  </details>
                  <details>
                    <summary className="min-h-11 py-2 font-semibold">
                      Draft picks · {picks.length}
                    </summary>
                    <ul className="office-scroll-list">
                      {picks.map((pick) =>
                        checklist(
                          {
                            fromTeam: item.team,
                            toTeam: destinations[0] ?? "",
                            pickId: pick.id,
                            pick,
                          },
                          <PickDescription pick={pick} />,
                        ),
                      )}
                    </ul>
                  </details>
                </>
              );
            }}
          </OfficeQueryView>
        )}
      </fieldset>
    </Panel>
  );
}

function SavedTradeColumn({
  team,
  signed,
  assets,
  editable,
  onSign,
}: {
  team: string;
  signed: boolean;
  assets: BuilderAsset[];
  editable: boolean;
  onSign: (signed: boolean) => void;
}) {
  return (
    <Panel title={team}>
      <div className="panel-pad grid gap-3">
        <Signature
          team={team}
          signed={signed}
          disabled={!editable}
          onChange={onSign}
        />
        {assets.length ? (
          <ul
            className="divide-y divide-line"
            aria-label={`${team} outgoing assets`}
          >
            {assets.map((asset) => (
              <li className="trade-asset-row" key={assetKey(asset)}>
                <span>{assetName(asset)}</span>
                <span className="ml-auto text-muted">To</span>
                <TeamChip abbr={asset.toTeam} size={20} />
              </li>
            ))}
          </ul>
        ) : (
          <p className="text-muted">No outgoing assets.</p>
        )}
      </div>
    </Panel>
  );
}

function ChecklistItems({ assets }: { assets: BuilderAsset[] }) {
  return (
    <ul className="panel-pad grid gap-3">
      {assets.map((asset) => (
        <li key={assetKey(asset)}>
          <span aria-hidden="true" className="trade-print-box" />
          {assetName(asset)} · {asset.fromTeam} → {asset.toTeam}
        </li>
      ))}
    </ul>
  );
}

function ApprovedChecklist({
  trade,
  picks,
  reset,
}: {
  trade: Trade;
  picks: Map<number, Pick>;
  reset: () => void;
}) {
  const assets = trade.assets.map((asset) => ({
    ...asset,
    pick:
      asset.pickId === undefined || asset.year
        ? undefined
        : picks.get(asset.pickId),
  }));
  return (
    <>
      <Panel
        title="Cards to swap"
        actions={
          <button
            className="action"
            type="button"
            onClick={() => {
              window.print();
            }}
          >
            Print checklist
          </button>
        }
      >
        <ChecklistItems assets={assets} />
        <div className="panel-pad">
          <button className="action" type="button" onClick={reset}>
            Start a new trade
          </button>
        </div>
      </Panel>
      {createPortal(
        <section className="trade-print">
          <h1>Cards to swap · Trade #{trade.id}</h1>
          <ChecklistItems assets={assets} />
        </section>,
        document.body,
      )}
    </>
  );
}

function Validation({ result }: { result: TradeValidation }) {
  return (
    <div className="grid gap-2">
      <p className={result.valid ? "text-win" : "text-loss"}>
        {result.valid
          ? "✓ League checks passed"
          : "× League checks found issues"}
      </p>
      {result.teams.length > 0 && (
        <div className="trade-verdict-grid">
          {result.teams.map((team) => {
            const over = team.capAfter > team.salaryCap;
            const invalid =
              team.rosterAfter > team.rosterMax ||
              team.rosterAfter < team.rosterMin;
            const capIssue = result.issues.some(
              (issue) =>
                issue.team === team.team && issue.code === "CAP_EXCEEDED",
            );
            const rosterIssue = result.issues.some(
              (issue) =>
                issue.team === team.team && issue.code === "ROSTER_LIMIT",
            );
            return (
              <div key={team.team} className="cluster">
                <TeamChip abbr={team.team} size={20} />
                <span className={capIssue ? "text-loss" : ""}>
                  Cap {team.capBefore} → {team.capAfter} / {team.salaryCap}
                  {over &&
                    (capIssue ? " · Over cap" : " · Existing cap overage")}
                </span>
                <span className={rosterIssue ? "text-loss" : ""}>
                  Roster {team.rosterBefore} → {team.rosterAfter}
                  {invalid &&
                    (rosterIssue
                      ? " · Outside limits"
                      : " · Existing roster exception")}
                </span>
              </div>
            );
          })}
        </div>
      )}
      {result.issues.length > 0 && (
        <ul className="ml-5 list-disc text-[13px]">
          {result.issues.map((issue, index) => (
            <li key={index}>{issue.message}</li>
          ))}
        </ul>
      )}
    </div>
  );
}

function TradeEditor({
  selected,
  ready,
  status,
  onSaved,
}: {
  selected?: Trade;
  ready: boolean;
  status: Status;
  onSaved: (trade: Trade, picks?: Map<number, Pick>) => void;
}) {
  const [form, setForm] = useState<
    Omit<TradeRequest, "assets"> & { assets: BuilderAsset[] }
  >(selected ?? newTrade);
  const [reason, setReason] = useState("");
  const action = useOfficeAction(
    "trades",
    "trade-validation",
    "teams",
    "draft",
    "free-agency",
    "contracts",
  );
  const open = !selected || selected.status === "PENDING";
  const complete = form.participants.every(
    ({ team }) =>
      team &&
      form.assets.some(
        (asset) => asset.toTeam === team || asset.fromTeam === team,
      ),
  );
  const request = tradeBody(form);
  const [overrideDraft, setOverrideDraft] = useState("");
  const [settledNotes, setSettledNotes] = useState(request.notes);
  const [retryAt, setRetryAt] = useState(0);
  useEffect(() => {
    if (settledNotes === request.notes) return;
    const timer = setTimeout(() => {
      setSettledNotes(request.notes);
    }, 350);
    return () => {
      clearTimeout(timer);
    };
  }, [request.notes, settledNotes]);
  useEffect(() => {
    if (!retryAt) return;
    const timer = setTimeout(
      () => {
        setRetryAt(0);
      },
      Math.max(0, retryAt - Date.now()),
    );
    return () => {
      clearTimeout(timer);
    };
  }, [retryAt]);
  const notesTooLong =
    new TextEncoder().encode(request.notes ?? "").length > 1000;
  const reasonTooLong = new TextEncoder().encode(reason.trim()).length > 1000;
  const validate =
    ready &&
    open &&
    complete &&
    !notesTooLong &&
    !retryAt &&
    request.notes === settledNotes;
  const validationKey = JSON.stringify([
    validate && request,
    status.seasonYear,
    status.phase,
    status.tradeDeadlinePassed,
  ]);
  const query = useOfficeQuery(
    `trade-validation:${validationKey}`,
    async (signal) => {
      if (!validate) return null;
      try {
        return await action.api.validateTrade(form, signal);
      } catch (error) {
        if (error instanceof ApiError && error.retryAfter)
          setRetryAt(Date.now() + error.retryAfter);
        throw error;
      }
    },
    validate ? 5000 : 0,
    "trade-validation",
  );
  const verdict =
    validate && !query.error && !query.stale && !query.refreshing
      ? query.data
      : undefined;
  const allSigned = form.participants.every(({ signed }) => signed);
  const allowOverride = Boolean(
    verdict?.issues.length &&
    verdict.issues.every((issue) => issue.overridable),
  );
  const approve = allSigned && (Boolean(verdict?.valid) || allowOverride);
  const canSave = verdict?.canSubmit;
  const approved = selected?.status === "APPROVED";
  const blocked = action.busy || query.loading;
  function revise(changes: Partial<typeof form>) {
    setOverrideDraft("");
    setForm({
      ...form,
      ...changes,
      participants: (changes.participants ?? form.participants).map(
        ({ team }) => ({ team, signed: false }),
      ),
    });
  }
  function setParticipant(position: number, team: string) {
    const replaced = form.participants[position]?.team;
    revise({
      participants: form.participants.map((item, index) =>
        index === position ? { team, signed: false } : item,
      ),
      assets: form.assets.filter(
        (asset) => asset.fromTeam !== replaced && asset.toTeam !== replaced,
      ),
    });
  }
  async function save() {
    if (!canSave || blocked) return;
    const pending = await action.run(
      () => action.api.proposeTrade(form),
      "Trade saved as pending.",
      undefined,
      ["trades"],
    );
    if (pending) onSaved(pending);
  }
  async function approveTrade() {
    if (!approve || blocked || !verdict) return;
    const confirmation = {
      title: allowOverride
        ? "Approve with an override?"
        : "Approve this trade?",
      content: (
        <ScrollRegion
          className="max-h-[40vh] overflow-auto free-text"
          label="Trade review"
        >
          <ChecklistItems assets={form.assets} />
          {request.notes && (
            <p className="whitespace-pre-wrap">{request.notes}</p>
          )}
          {allowOverride && (
            <ul className="list-disc pl-5">
              {verdict.issues.map((issue, index) => (
                <li key={index}>{issue.message}</li>
              ))}
            </ul>
          )}
        </ScrollRegion>
      ),
      detail: allowOverride
        ? "Delegates will see the override reason in the public transaction feed."
        : "Review each transfer against the signed JPD.",
      label: allowOverride ? "Approve with override" : "Approve trade",
      reason: allowOverride
        ? { label: "Public override reason", initial: overrideDraft }
        : undefined,
    };
    const signatures = form.participants
      .filter(({ signed }) => signed)
      .map(({ team }) => team);
    const finished = await action.run(
      async ({ reason: overrideReason }) => {
        setOverrideDraft(overrideReason);
        const version = allowOverride ? verdict.validationVersion : undefined;
        try {
          return selected
            ? await action.api.approveTrade(
                selected.id,
                signatures,
                overrideReason || undefined,
                version,
              )
            : await action.api.approveNewTrade(
                form,
                overrideReason || undefined,
                version,
              );
        } catch (error) {
          if (error instanceof ApiError && error.status === 409)
            action.refresh(["trades", "trade-validation", "teams"]);
          throw error;
        }
      },
      "Trade approved.",
      confirmation,
    );
    if (finished)
      onSaved(
        finished,
        new Map(
          form.assets.flatMap(({ pick }) => (pick ? [[pick.id, pick]] : [])),
        ),
      );
  }

  return (
    <>
      {status.tradeDeadlinePassed && (
        <div role="status" className="panel panel-pad border-loss text-loss">
          The trade deadline has passed. New trades are closed.
        </div>
      )}
      <div className="cluster">
        <h2 className="text-[24px]">
          {selected
            ? `Trade #${String(selected.id)} · ${words(selected.status)}`
            : "Trade builder"}
        </h2>
        {!selected && form.participants.length === 2 && (
          <button
            type="button"
            className="action ml-auto"
            disabled={action.busy}
            onClick={() => {
              revise({
                participants: [
                  ...form.participants,
                  { team: "", signed: false },
                ],
              });
            }}
          >
            Add third team
          </button>
        )}
      </div>
      {!selected && (
        <p className="text-muted">{form.assets.length} of 64 assets selected</p>
      )}
      <div className="trade-columns">
        {form.participants.map((item, index) => {
          const assets = form.assets.filter(
            (asset) => asset.fromTeam === item.team,
          );
          const sign = (signed: boolean) => {
            setForm({
              ...form,
              participants: form.participants.map((item, position) =>
                position === index ? { ...item, signed } : item,
              ),
            });
          };
          return selected ? (
            <SavedTradeColumn
              key={item.team}
              team={item.team}
              signed={item.signed}
              assets={assets}
              editable={ready && open && !action.busy}
              onSign={sign}
            />
          ) : (
            <TradeColumn
              key={index}
              item={item}
              position={index}
              participants={form.participants}
              assets={assets}
              atLimit={form.assets.length >= 64}
              disabled={action.busy}
              onRemove={
                index === 2
                  ? () => {
                      const removed = item.team;
                      revise({
                        participants: form.participants.slice(0, 2),
                        assets: form.assets.filter(
                          (asset) =>
                            asset.fromTeam !== removed &&
                            asset.toTeam !== removed,
                        ),
                      });
                    }
                  : undefined
              }
              onTeam={(team) => {
                setParticipant(index, team);
              }}
              onSign={sign}
              onAsset={(asset, checked) => {
                const rest = form.assets.filter(
                  (previous) => assetKey(previous) !== assetKey(asset),
                );
                revise({ assets: checked ? [...rest, asset] : rest });
              }}
            />
          );
        })}
      </div>
      {(!selected ||
        Boolean(selected.notes) ||
        Boolean(selected.decisionNotes)) && (
        <Panel title="Paper agreement">
          <div className="panel-pad grid grid-cols-1 gap-3">
            {!selected ? (
              <label className="form-label">
                Pick protections and JPD notes
                <textarea
                  className="field"
                  rows={2}
                  aria-invalid={notesTooLong}
                  value={form.notes ?? ""}
                  disabled={action.busy}
                  onChange={(event) => {
                    revise({ notes: event.target.value });
                  }}
                />
              </label>
            ) : (
              selected.notes && (
                <p className="free-text whitespace-pre-wrap">
                  {selected.notes}
                </p>
              )
            )}
            {notesTooLong && (
              <p role="alert" className="text-loss">
                Agreement notes are limited to 1,000 bytes.
              </p>
            )}
            {selected?.decisionNotes && (
              <p className="text-muted free-text whitespace-pre-wrap">
                {selected.decisionNotes}
              </p>
            )}
          </div>
        </Panel>
      )}
      {(open || approved || action.error) && (
        <div className="panel panel-pad trade-verdict grid grid-cols-1 gap-3">
          <p className="sr-only" role="status">
            {verdict?.valid
              ? "League checks passed"
              : verdict &&
                "Trade issues · " +
                  verdict.issues
                    .map((issue) =>
                      [issue.team, issue.message].filter(Boolean).join(" · "),
                    )
                    .join(" ")}
          </p>
          {!!retryAt && (
            <p role="status">
              Too many requests. Trade checks will retry automatically.
            </p>
          )}
          {action.error && <ErrorPanel error={action.error} />}
          {open &&
            (complete ? (
              <OfficeQueryView query={query} rows={2}>
                {(data) => data && !query.error && <Validation result={data} />}
              </OfficeQueryView>
            ) : (
              <p className="text-muted">
                Choose the participating teams and move at least one asset to or
                from each team.
              </p>
            ))}
          <div className="cluster">
            {open && (
              <button
                className="action primary"
                type="button"
                disabled={!approve || action.busy}
                aria-disabled={!approve || blocked}
                onClick={() => void approveTrade()}
              >
                {allowOverride ? "Override with reason" : "Approve trade"}
              </button>
            )}
            {!selected && (
              <button
                className="action"
                type="button"
                disabled={!canSave || action.busy}
                aria-disabled={!canSave || blocked}
                onClick={() => void save()}
              >
                Save as pending
              </button>
            )}
            {(selected?.status === "PENDING" ||
              selected?.status === "APPROVED") && (
              <label className="form-label min-w-0">
                {open
                  ? "Private rejection reason (optional)"
                  : "Public reversal reason"}
                <input
                  className="field"
                  aria-invalid={reasonTooLong}
                  disabled={action.busy || !ready}
                  value={reason}
                  onChange={(event) => {
                    setReason(event.target.value);
                  }}
                />
              </label>
            )}
            {reasonTooLong && (
              <p role="alert" className="text-loss">
                Reasons are limited to 1,000 bytes.
              </p>
            )}
            {selected?.status === "PENDING" && (
              <button
                className="action danger"
                type="button"
                disabled={action.busy || !ready || reasonTooLong}
                onClick={() =>
                  void action.run(
                    () => action.api.rejectTrade(selected.id, reason.trim()),
                    "Trade rejected.",
                    {
                      title: "Reject this trade?",
                      label: "Reject",
                      danger: true,
                    },
                    ["trades"],
                  )
                }
              >
                Reject trade
              </button>
            )}
            {selected?.status === "APPROVED" && (
              <button
                className="action danger"
                type="button"
                disabled={
                  action.busy || !ready || !reason.trim() || reasonTooLong
                }
                onClick={() =>
                  void action.run(
                    () => action.api.revertTrade(selected.id, reason.trim()),
                    "Trade reverted.",
                    {
                      title: "Revert the approved trade?",
                      detail: "Delegates will see the following reason.",
                      content: <p className="free-text">{reason.trim()}</p>,
                      label: "Revert trade",
                      danger: true,
                    },
                  )
                }
              >
                Revert trade
              </button>
            )}
          </div>
        </div>
      )}
    </>
  );
}

function TradesWorkspace({
  status,
  ready,
}: {
  status: Status;
  ready: boolean;
}) {
  const [selectedId, setSelectedId] = useState<number>();
  const [checklist, setChecklist] = useState<Map<number, Pick>>();
  const [reset, setReset] = useState(0);
  const [offset, setOffset] = useState(0);
  const { api, busy } = useOffice();
  const list = useOfficeQuery(
    `trades:${String(offset)}`,
    (signal) => api.trades({ offset, limit: 20 }, signal),
    5000,
    "trades",
  );
  const selected = useOfficeQuery(
    `trade:${String(selectedId ?? "new")}`,
    (signal) =>
      selectedId === undefined
        ? Promise.resolve(null)
        : api.trade(selectedId, signal),
    selectedId === undefined ? 0 : 5000,
    "trades",
  );
  function clear() {
    setSelectedId(undefined);
    setChecklist(undefined);
    setReset((value) => value + 1);
  }
  if (
    selectedId !== undefined &&
    selected.error instanceof ApiError &&
    selected.error.status === 404
  )
    clear();

  function saved(trade: Trade, picks?: Map<number, Pick>) {
    setSelectedId(trade.id);
    setChecklist(picks);
  }
  return (
    <>
      <PageTitle
        title="Trades"
        detail="Review signed Joint Private Directives and the movement of player cards."
        actions={
          <button
            className="action"
            onClick={clear}
            type="button"
            disabled={busy}
          >
            New trade
          </button>
        }
      />
      <Panel title="Saved trades">
        <OfficeQueryView query={list} rows={2}>
          {({ trades, nextOffset }) => (
            <>
              {trades.length ? (
                <div className="panel-pad cluster">
                  {trades.map((trade) => (
                    <button
                      type="button"
                      className="action"
                      aria-pressed={selectedId === trade.id}
                      key={trade.id}
                      disabled={busy}
                      onClick={() => {
                        saved(trade);
                      }}
                    >
                      #{trade.id} ·{" "}
                      {trade.participants.map(({ team }) => team).join(" / ")} ·{" "}
                      {words(trade.status)}
                    </button>
                  ))}
                </div>
              ) : (
                <Empty>
                  {offset
                    ? "This page has no saved trades."
                    : "Trades appear here after the first paper agreement is entered."}
                </Empty>
              )}
              {(offset > 0 || nextOffset !== null) && (
                <div className="panel-pad cluster">
                  {offset > 0 && (
                    <button
                      type="button"
                      className="action"
                      onClick={() => {
                        setOffset(Math.max(0, offset - 20));
                      }}
                    >
                      Previous trades
                    </button>
                  )}
                  {nextOffset !== null && (
                    <button
                      type="button"
                      className="action"
                      onClick={() => {
                        setOffset(nextOffset);
                      }}
                    >
                      Next trades
                    </button>
                  )}
                </div>
              )}
            </>
          )}
        </OfficeQueryView>
      </Panel>
      {selectedId === undefined ? (
        <TradeEditor
          key={reset}
          ready={ready}
          status={status}
          onSaved={saved}
        />
      ) : (
        <OfficeQueryView query={selected} rows={3}>
          {(trade) =>
            trade && (
              <>
                {trade.status === "APPROVED" &&
                  !selected.error &&
                  !selected.refreshing && (
                    <ApprovedChecklist
                      trade={trade}
                      picks={checklist ?? new Map()}
                      reset={clear}
                    />
                  )}
                <TradeEditor
                  key={JSON.stringify(trade)}
                  selected={trade}
                  ready={ready && !selected.error && !selected.refreshing}
                  status={status}
                  onSaved={saved}
                />
              </>
            )
          }
        </OfficeQueryView>
      )}
    </>
  );
}

export function TradesPage() {
  const overview = useOverview();
  return (
    <OfficeQueryView query={overview}>
      {({ status }) => (
        <TradesWorkspace
          key={status.seasonYear}
          status={status}
          ready={!overview.error && !overview.refreshing}
        />
      )}
    </OfficeQueryView>
  );
}
