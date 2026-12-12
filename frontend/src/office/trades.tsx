import { useEffect, useState, type ReactNode } from "react";
import { createPortal } from "react-dom";
import { api } from "../api/client";
import { ApiError } from "../api/transport";
import type { Pick, Status, Trade, TradeAsset, TradeRequest, TradeValidation } from "../api/types";
import { PickDescription } from "../public/components";
import { OfficeQueryView } from "./query-view";
import { Empty, ErrorPanel, PageTitle, Panel, TeamChip } from "../ui/ui";
import { words } from "../ui/format";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";
import { OfficeTeamSelect } from "./fields";

const newTrade: TradeRequest = { participants: [{ team: "", signed: false }, { team: "", signed: false }], assets: [], notes: "" };

type BuilderAsset = TradeAsset & { pick?: Pick };

function assetKey(asset: TradeAsset) {
  return asset.playerSlug ?? `pick:${asset.pickId}`;
}

function assetName(asset: BuilderAsset): ReactNode {
  if (asset.playerSlug) return asset.playerName ?? asset.playerSlug;
  if (asset.pick) return <PickDescription pick={asset.pick} />;
  if (asset.pickId && asset.year && asset.round && asset.originalTeam)
    return `${asset.originalTeam} ${asset.year} round ${asset.round} pick`;
  return `Pick asset #${asset.pickId}`;
}

function Signature({ team, signed, disabled, onChange }: {
  team: string; signed: boolean; disabled: boolean; onChange: (signed: boolean) => void;
}) {
  return <label className="flex min-h-11 items-center gap-2">
    <input type="checkbox" className="accent-accent" checked={signed} disabled={disabled || !team}
      aria-label={team ? `JPD signature recorded for ${team}` : "JPD signature recorded"}
      onChange={(event) => onChange(event.target.checked)} /> JPD signature recorded
  </label>;
}

function TradeColumn({ item, position, participants, assets, atLimit, disabled, onTeam, onSign, onAsset, onRemove }: {
  item: TradeRequest["participants"][number]; position: number;
  participants: TradeRequest["participants"]; assets: BuilderAsset[]; atLimit: boolean; disabled: boolean;
  onTeam: (team: string) => void; onSign: (signed: boolean) => void; onAsset: (asset: BuilderAsset, selected: boolean) => void; onRemove?: () => void;
}) {
  const query = useOfficeQuery(`trade-team:${item.team}`, (signal) => item.team ? api.team(item.team, signal) : Promise.resolve(null), 0, "teams");
  const destinations = participants.filter(({ team }) => team && team !== item.team).map(({ team }) => team);
  function checklist(asset: BuilderAsset, label: ReactNode) {
    const selected = assets.find((item) => assetKey(item) === assetKey(asset));
    return <li className="grid border-t border-line" key={assetKey(asset)}>
      <label className="trade-asset-row">
        <input type="checkbox" checked={!!selected} className="accent-accent" disabled={disabled || !destinations.length || (atLimit && !selected)}
          onChange={(event) => onAsset(asset, event.target.checked)} />
        <span>{label}</span>
      </label>
      {selected && destinations.length > 1 && <label className="form-label trade-destination">Send {assetName(asset)} to
        <select className="field" value={selected.toTeam} disabled={disabled} onChange={(event) => onAsset({ ...selected, toTeam: event.target.value }, true)}>
          {destinations.map((team) => <option key={team}>{team}</option>)}
        </select></label>}
    </li>;
  }
  return <Panel title={item.team || `Team ${position + 1}`} actions={onRemove &&
    <button className="action" type="button" disabled={disabled} onClick={onRemove}>Remove team</button>}>
    <fieldset className="panel-pad grid gap-3" disabled={disabled}>
      <OfficeTeamSelect filter={(team) => team === item.team || !participants.some((item) => item.team === team)}
        value={item.team} onChange={onTeam} label={`Team ${position + 1}`} all="Choose a team" />
      <Signature team={item.team} signed={item.signed} disabled={disabled} onChange={onSign} />
      {!!item.team && <OfficeQueryView query={query} rows={4}>{(data) => {
        if (!data) return null;
        const picks = data.picks.filter((pick) => pick.status === "AVAILABLE" && pick.ownerTeam === item.team);
        return <>
          <details open><summary className="min-h-11 py-2 font-semibold">Roster · {data.roster.length}</summary>
            <ul className="office-scroll-list">{data.roster.map((player) => checklist({ fromTeam: item.team, toTeam: destinations[0] ?? "", playerSlug: player.slug, playerName: player.name }, <>
              {player.name}{" "}<span className="text-muted">{player.salaryCost} cost</span>
            </>))}</ul>
          </details>
          <details><summary className="min-h-11 py-2 font-semibold">Draft picks · {picks.length}</summary>
            <ul className="office-scroll-list">{picks.map((pick) => checklist({
              fromTeam: item.team, toTeam: destinations[0] ?? "", pickId: pick.id, pick,
            }, <PickDescription pick={pick} />))}</ul>
          </details>
        </>;
      }}</OfficeQueryView>}
    </fieldset>
  </Panel>;
}

function SavedTradeColumn({ team, signed, assets, editable, onSign }: {
  team: string; signed: boolean; assets: BuilderAsset[]; editable: boolean; onSign: (signed: boolean) => void;
}) {
  return <Panel title={team}><div className="panel-pad grid gap-3">
    <Signature team={team} signed={signed} disabled={!editable} onChange={onSign} />
    {assets.length ? <ul className="divide-y divide-line" aria-label={`${team} outgoing assets`}>
      {assets.map((asset) => <li className="trade-asset-row" key={assetKey(asset)}>
        <span>{assetName(asset)}</span><span className="ml-auto text-muted">To</span><TeamChip abbr={asset.toTeam} size={20} />
      </li>)}
    </ul> : <p className="text-muted">No outgoing assets.</p>}
  </div></Panel>;
}

function ChecklistItems({ assets }: { assets: BuilderAsset[] }) {
  return <ul className="panel-pad grid gap-3">{assets.map((asset) => <li key={assetKey(asset)}>
    <span aria-hidden="true" className="trade-print-box" />{assetName(asset)} · {asset.fromTeam} → {asset.toTeam}
  </li>)}</ul>;
}

function ApprovedChecklist({ trade, picks, reset }: { trade: Trade; picks: Map<number, Pick>; reset: () => void }) {
  const assets = trade.assets.map((asset) => ({ ...asset, pick: asset.pickId === undefined ? undefined : picks.get(asset.pickId) }));
  return <>
    <Panel title="Cards to swap" actions={<button className="action" type="button" onClick={() => window.print()}>Print checklist</button>}>
      <ChecklistItems assets={assets} />
      <div className="panel-pad"><button className="action" type="button" onClick={reset}>Start a new trade</button></div>
    </Panel>
    {createPortal(<section className="trade-print"><h1>Cards to swap · Trade #{trade.id}</h1><ChecklistItems assets={assets} /></section>, document.body)}
  </>;
}

function Validation({ result }: { result: TradeValidation }) {
  return <div className="grid gap-2">
    <p role="status" className={result.valid ? "text-win" : "text-loss"}>{result.valid ? "✓ League checks passed" : "× League checks found issues"}</p>
    {result.teams.length > 0 && <div className="trade-verdict-grid">{result.teams.map((team) => {
      const over = team.capAfter > team.salaryCap;
      const invalid = team.rosterAfter > team.rosterMax || team.rosterAfter < team.rosterMin;
      const capIssue = result.issues.some((issue) => issue.team === team.team && issue.code === "CAP_EXCEEDED");
      const rosterIssue = result.issues.some((issue) => issue.team === team.team && issue.code === "ROSTER_LIMIT");
      return <div key={team.team} className="cluster">
        <TeamChip abbr={team.team} size={20} />
        <span className={capIssue ? "text-loss" : ""}>Cap {team.capBefore} → {team.capAfter} / {team.salaryCap}{over && (capIssue ? " · Over cap" : " · Existing cap overage")}</span>
        <span className={rosterIssue ? "text-loss" : ""}>Roster {team.rosterBefore} → {team.rosterAfter}{invalid && (rosterIssue ? " · Outside limits" : " · Existing roster exception")}</span>
      </div>;
    })}</div>}
    {result.issues.length > 0 && <ul className="ml-5 list-disc text-[13px]">{result.issues.map((issue, index) => <li key={index}>{issue.message}</li>)}</ul>}
  </div>;
}

function TradeEditor({ selected, ready, status, onSaved }: {
  selected?: Trade; ready: boolean; status: Status; onSaved: (trade: Trade, picks?: Map<number, Pick>) => void;
}) {
  const [form, setForm] = useState<Omit<TradeRequest, "assets"> & { assets: BuilderAsset[] }>(selected ?? newTrade);
  const [reason, setReason] = useState("");
  const action = useOfficeAction("trades", "trade-validation", "teams", "draft", "free-agency", "contracts");
  const open = !selected || selected.status === "PENDING";
  const complete = form.participants.every(({ team }) => team && form.assets.some((asset) => asset.toTeam === team || asset.fromTeam === team));
  const request = {
    participants: form.participants,
    assets: form.assets.map(({ fromTeam, toTeam, playerSlug, pickId }) =>
      playerSlug ? { fromTeam, toTeam, playerSlug } : { fromTeam, toTeam, pickId: pickId! }),
    notes: form.notes?.trim() ?? null,
  };
  const validationKey = JSON.stringify([request, open, status.seasonYear, status.phase, status.tradeDeadlinePassed, ready]);
  const validate = ready && open && complete;
  const query = useOfficeQuery(`trade-validation:${validationKey}`, (signal) =>
    validate ? action.api.validateTrade(request, signal) : Promise.resolve(null), validate ? 5000 : 0, "trade-validation");
  const verdict = validate && !query.error && !query.loading && !query.stale && !query.refreshing ? query.data : undefined;
  const allSigned = form.participants.every(({ signed }) => signed);
  const allowOverride = Boolean(verdict?.issues.length && verdict.issues.every((issue) => issue.overridable));
  const approve = allSigned && (verdict?.valid || allowOverride);
  const canSave = verdict && !verdict.issues.some(({ code }) => code === "ASSET_UNAVAILABLE") && status.phase !== "COMPLETE";

  function setParticipant(position: number, team: string) {
    setForm((old) => ({
      ...old, participants: old.participants.map((item, index) => index === position ? { team, signed: false } : item),
      assets: old.assets.filter((asset) => asset.fromTeam !== old.participants[position]?.team && asset.toTeam !== old.participants[position]?.team),
    }));
  }
  async function save() {
    const pending = await action.run(() => action.api.proposeTrade(request), "Trade saved as pending.", undefined, ["trades"]);
    if (pending) onSaved(pending);
  }
  async function approveTrade() {
    const confirmation = {
      title: allowOverride ? "Approve with an override?" : "Approve this trade?",
      content: allowOverride ? <ul className="list-disc pl-5">{verdict?.issues.map((issue, index) => <li key={index}>{issue.message}</li>)}</ul> : undefined,
      detail: allowOverride ? undefined : "The listed players and picks will move to their destination teams.",
      label: allowOverride ? "Approve with override" : "Approve trade",
      reason: allowOverride ? { label: "Override reason" } : undefined,
    };
    const signatures = form.participants.filter(({ signed }) => signed).map(({ team }) => team);
    const finished = await action.run(({ reason: overrideReason }) => selected ?
      action.api.approveTrade(selected.id, signatures, overrideReason || undefined) :
      action.api.approveNewTrade(request, overrideReason || undefined), "Trade approved.", confirmation);
    if (finished) onSaved(finished, new Map(form.assets.flatMap(({ pick }) => pick ? [[pick.id, pick]] : [])));
  }

  return <>
    {status.tradeDeadlinePassed && <div role="status" className="panel panel-pad border-loss text-loss">The trade deadline has passed. New trades are closed.</div>}
    <div className="cluster">
      <h2 className="text-[24px]">{selected ? `Trade #${selected.id} · ${words(selected.status)}` : "Trade builder"}</h2>
      {!selected && form.participants.length === 2 && <button type="button" className="action ml-auto" disabled={action.busy} onClick={() =>
        setForm({ ...form, participants: [...form.participants, { team: "", signed: false }] })}>Add third team</button>}
    </div>
    {!selected && <p className="text-muted">{form.assets.length} of 64 assets selected</p>}
    <div className="trade-columns">
      {form.participants.map((item, index) => {
        const assets = form.assets.filter((asset) => asset.fromTeam === item.team);
        const sign = (signed: boolean) => setForm({ ...form, participants: form.participants.map((item, position) => position === index ? { ...item, signed } : item) });
        return selected ? <SavedTradeColumn key={item.team} team={item.team} signed={item.signed} assets={assets}
          editable={ready && open && !action.busy} onSign={sign} /> :
          <TradeColumn key={index} item={item} position={index} participants={form.participants} assets={assets} atLimit={form.assets.length >= 64} disabled={action.busy}
            onRemove={index === 2 ? () => {
              const removed = form.participants[2]!.team;
              setForm({ ...form, participants: form.participants.slice(0, 2), assets: form.assets.filter((asset) => asset.fromTeam !== removed && asset.toTeam !== removed) });
            } : undefined}
            onTeam={(team) => setParticipant(index, team)} onSign={sign}
            onAsset={(asset, checked) => {
              const rest = form.assets.filter((previous) => assetKey(previous) !== assetKey(asset));
              setForm({ ...form, assets: checked ? [...rest, asset] : rest });
            }} />;
      })}
    </div>
    <Panel title="Paper agreement"><div className="panel-pad grid gap-3">
      {!selected ? <label className="form-label">Pick protections and JPD notes
        <textarea className="field" rows={2} value={form.notes ?? ""} disabled={action.busy} onChange={(event) => setForm({ ...form, notes: event.target.value })} />
      </label> : selected.notes && <p>{selected.notes}</p>}
      {(selected?.status === "PENDING" || selected?.status === "APPROVED") && <label className="form-label">Decision reason
        <input className="field" disabled={action.busy || !ready} value={reason} onChange={(event) => setReason(event.target.value)} />
      </label>}
      {selected?.decisionNotes && <p className="text-muted">{selected.decisionNotes}</p>}
    </div></Panel>
    <div className="panel panel-pad trade-verdict grid gap-3">
      {action.error && <ErrorPanel error={action.error} />}
      {open && (complete ? <OfficeQueryView query={query} rows={2}>{(data) => data && !query.error && <Validation result={data} />}</OfficeQueryView> : <p className="text-muted">Choose the participating teams and move at least one asset to or from each team.</p>)}
      <div className="cluster">
        {open && <button className="action primary" type="button" disabled={!approve || action.busy} onClick={() => void approveTrade()}>{allowOverride ? "Override with reason" : "Approve trade"}</button>}
        {!selected && <button className="action" type="button" disabled={!canSave || action.busy} onClick={() => void save()}>Save as pending</button>}
        {selected?.status === "PENDING" && <button className="action danger" type="button" disabled={action.busy || !ready} onClick={() =>
          void action.run(() => action.api.rejectTrade(selected.id, reason.trim()), "Trade rejected.", { title: "Reject this trade?", label: "Reject", danger: true }, ["trades"])
        }>Reject trade</button>}
        {selected?.status === "APPROVED" && <button className="action danger" type="button" disabled={action.busy || !ready || !reason.trim()} onClick={() =>
          void action.run(() => action.api.revertTrade(selected.id, reason.trim()), "Trade reverted.", { title: "Revert the approved trade?", label: "Revert trade", danger: true })
        }>Revert trade</button>}
      </div>
    </div>
  </>;
}

function TradesWorkspace({ status, ready }: { status: Status; ready: boolean }) {
  const [selectedId, setSelectedId] = useState<number>();
  const [checklist, setChecklist] = useState<Map<number, Pick>>();
  const [reset, setReset] = useState(0);
  const [offset, setOffset] = useState(0);
  const { api, busy } = useOffice();
  const list = useOfficeQuery(`trades:${offset}`, (signal) => api.trades({ offset, limit: 20 }, signal), 0, "trades");
  const selected = useOfficeQuery(`trade:${selectedId}`, (signal) =>
    selectedId === undefined ? Promise.resolve(null) : api.trade(selectedId, signal), selectedId === undefined ? 0 : 5000, "trades");
  function clear() {
    setSelectedId(undefined);
    setChecklist(undefined);
    setReset((value) => value + 1);
  }
  useEffect(() => {
    if (selected.error instanceof ApiError && selected.error.status === 404) clear();
  }, [selected.error]);

  function saved(trade: Trade, picks?: Map<number, Pick>) {
    setSelectedId(trade.id);
    setChecklist(picks);
  }
  return <>
    <PageTitle title="Trades" detail="Review signed Joint Private Directives and the movement of player cards." actions={
      <button className="action" onClick={clear} type="button" disabled={busy}>New trade</button>} />
    <Panel title="Saved trades">
      <OfficeQueryView query={list} rows={2}>{({ trades, nextOffset }) => <>
        {trades.length ? <div className="panel-pad cluster">{trades.map((trade) =>
          <button type="button" className="action" aria-pressed={selectedId === trade.id} key={trade.id} disabled={busy}
            onClick={() => saved(trade)}>#{trade.id} · {trade.participants.map(({ team }) => team).join(" / ")} · {words(trade.status)}</button>)}</div> :
          <Empty>{offset ? "This page has no saved trades." : "Trades appear here after the first paper agreement is entered."}</Empty>}
        {(offset > 0 || nextOffset !== null) && <div className="panel-pad cluster">
          {offset > 0 && <button type="button" className="action" onClick={() => setOffset(Math.max(0, offset - 20))}>Previous trades</button>}
          {nextOffset !== null && <button type="button" className="action" onClick={() => setOffset(nextOffset)}>Next trades</button>}
        </div>}
      </>}</OfficeQueryView>
    </Panel>
    {selectedId === undefined ? <TradeEditor key={reset} ready={ready} status={status} onSaved={saved} /> : <OfficeQueryView query={selected} rows={3}>{(trade) => trade &&
      (checklist && trade.status === "APPROVED" && !selected.error && !selected.refreshing ? <ApprovedChecklist trade={trade} picks={checklist} reset={clear} /> :
        <TradeEditor key={JSON.stringify(trade)} selected={trade} ready={ready && !selected.error && !selected.refreshing} status={status} onSaved={saved} />)}</OfficeQueryView>}
  </>;
}

export function TradesPage() {
  const { api } = useOffice();
  const overview = useOfficeQuery("trade-overview", api.overview, 15_000);
  return <OfficeQueryView query={overview}>{({ status }) => <TradesWorkspace key={status.seasonYear} status={status}
    ready={!overview.error && !overview.refreshing} />}</OfficeQueryView>;
}
