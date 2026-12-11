import { useState } from "react";
import { api } from "../api/client";
import type { Trade, TradeAsset, TradeRequest, TradeValidation } from "../api/types";
import { useTeams } from "../public/competition";
import { PickDescription, TeamSelect } from "../public/components";
import { QueryView } from "../ui/query-view";
import { useLeagueStatus } from "../ui/status";
import { Empty, ErrorPanel, PageTitle, Panel, TeamChip } from "../ui/ui";
import { words } from "../ui/format";
import { useOfficeAction, useOfficeQuery } from "./context";

const newTrade: TradeRequest = { participants: [{ team: "", signed: false }, { team: "", signed: false }], assets: [], notes: "" };

function assetKey(asset: TradeAsset) {
  return asset.playerSlug ?? `pick:${asset.pickId}`;
}

function assetName(asset: TradeAsset) {
  return asset.playerSlug ? asset.playerName ?? "Player" : `Pick asset #${asset.pickId}`;
}

function TradeColumn({ names, item, position, participants, assets, disabled, canSign, onTeam, onSign, onAsset, onRemove }: {
  names: Record<string, string>; item: TradeRequest["participants"][number]; position: number;
  participants: TradeRequest["participants"]; assets: TradeAsset[]; disabled: boolean; canSign: boolean;
  onTeam: (team: string) => void; onSign: (signed: boolean) => void; onAsset: (asset: TradeAsset, selected: boolean) => void; onRemove?: () => void;
}) {
  const query = useOfficeQuery(`trade-team:${item.team}`, (signal) => item.team && !disabled ? api.team(item.team, signal) : Promise.resolve(null), 0, "teams");
  const destinations = participants.filter(({ team }) => team && team !== item.team).map(({ team }) => team);
  const choices = Object.fromEntries(Object.entries(names).filter(([team]) => team === item.team || !participants.some((item) => item.team === team)));
  function checklist(asset: TradeAsset, label: React.ReactNode) {
    const selected = assets.find((item) => assetKey(item) === assetKey(asset));
    return <li className="grid border-t border-line" key={assetKey(asset)}>
      <label className="trade-asset-row">
        <input type="checkbox" checked={!!selected} className="accent-accent" disabled={disabled || !destinations.length}
          onChange={(event) => onAsset(asset, event.target.checked)} />
        <span>{label}</span>
      </label>
      {selected && destinations.length > 1 && <label className="form-label trade-destination">Send {assetName(asset)} to
        <select className="field" value={selected.toTeam} disabled={disabled} onChange={(event) => onAsset({ ...selected, toTeam: event.target.value }, true)}>
          {destinations.map((team) => <option key={team}>{team}</option>)}
        </select></label>}
    </li>;
  }
  return <Panel title={item.team || `Team ${position + 1}`} actions={onRemove && <button className="action" type="button" onClick={onRemove}>Remove team</button>}>
    <div className="panel-pad grid gap-3">
      {!disabled && <TeamSelect names={choices} value={item.team} onChange={onTeam} label={`Team ${position + 1}`} all="Choose a team" />}
      <label className="flex min-h-11 items-center gap-2">
        <input type="checkbox" className="accent-accent" checked={item.signed} disabled={!canSign || !item.team}
          onChange={(event) => onSign(event.target.checked)} /> JPD signature recorded
      </label>
      {disabled ? assets.length ? <ul className="divide-y divide-line" aria-label={`${item.team} outgoing assets`}>
        {assets.map((asset) => <li className="trade-asset-row" key={assetKey(asset)}>
          <span>{assetName(asset)}</span><span className="ml-auto text-muted">To</span><TeamChip abbr={asset.toTeam} size={20} />
        </li>)}
      </ul> : <p className="text-muted">No outgoing assets.</p> : <QueryView query={query} rows={4}>{(data) => data && <>
        <details open><summary className="min-h-9 py-1 font-semibold">Roster · {data.roster.length}</summary>
          <ul className="office-scroll-list">{data.roster.map((player) => checklist({ fromTeam: item.team, toTeam: destinations[0] ?? "", playerSlug: player.slug, playerName: player.name }, <>
            {player.name}{" "}<span className="text-muted">{player.salaryCost} cost</span>
          </>))}</ul>
        </details>
        <details><summary className="min-h-9 py-1 font-semibold">Draft picks · {data.picks.length}</summary>
          <ul className="office-scroll-list">{data.picks.filter((pick) => pick.status !== "USED" && pick.status !== "FORFEITED")
            .map((pick) => checklist({ fromTeam: item.team, toTeam: destinations[0] ?? "", pickId: pick.id }, <PickDescription pick={pick} />))}</ul>
        </details>
      </>}</QueryView>}
    </div>
  </Panel>;
}

function Validation({ result }: { result: TradeValidation }) {
  return <div className="grid gap-2">
    <p className={result.valid ? "text-win" : "text-loss"}>{result.valid ? "✓ League checks passed" : "× League checks found issues"}</p>
    {result.teams.length > 0 && <div className="trade-verdict-grid">{result.teams.map((team) => {
      const over = team.capAfter > team.salaryCap;
      const invalid = team.rosterAfter > team.rosterMax || team.rosterAfter < team.rosterMin;
      return <div key={team.team} className="cluster">
        <TeamChip abbr={team.team} size={20} />
        <span className={over ? "text-loss" : ""}>Cap {team.capBefore} → {team.capAfter} / {team.salaryCap}{over && " · Over cap"}</span>
        <span className={invalid ? "text-loss" : ""}>Roster {team.rosterBefore} → {team.rosterAfter}{invalid && " · Outside limits"}</span>
      </div>;
    })}</div>}
    {result.issues.length > 0 && <ul className="ml-5 list-disc text-[13px]">{result.issues.map((issue, index) => <li key={index}>{issue.message}</li>)}</ul>}
  </div>;
}

function TradeEditor({ names, selected, onSaved, onReset }: {
  names: Record<string, string>; selected?: Trade; onSaved: (trade: Trade) => void; onReset: () => void;
}) {
  const [form, setForm] = useState<TradeRequest>(selected ?? newTrade);
  const [reason, setReason] = useState("");
  const [checklist, setChecklist] = useState<{ id: number; assets: TradeAsset[] }>();
  const { status } = useLeagueStatus();
  const action = useOfficeAction("trades", "trade-validation", "teams", "draft");
  const approvedTrade = useOfficeQuery(`confirmed-trade:${checklist?.id}`, (signal) =>
    checklist ? action.api.trade(checklist.id, signal) : Promise.resolve(null), 0, "trades");
  const open = !selected || selected.status === "PENDING";
  const complete = form.participants.every(({ team }) => team) && form.assets.length > 0;
  const validationKey = JSON.stringify([form.participants, form.assets, status?.tradeDeadlinePassed]);
  const query = useOfficeQuery(`trade-validation:${validationKey}`, (signal) =>
    open && complete ? action.api.validateTrade(form, signal) : Promise.resolve(null), 0, "trade-validation");
  const verdict = query.data;
  const allSigned = form.participants.every(({ signed }) => signed);
  const allowOverride = Boolean(verdict?.issues.length && verdict.issues.every((issue) => issue.overridable));
  const approve = allSigned && (verdict?.valid || allowOverride);

  function setParticipant(position: number, team: string) {
    setForm((old) => ({
      ...old, participants: old.participants.map((item, index) => index === position ? { team, signed: false } : item),
      assets: old.assets.filter((asset) => asset.fromTeam !== old.participants[position]?.team && asset.toTeam !== old.participants[position]?.team),
    }));
  }
  async function save() {
    const pending = await action.run(() => action.api.proposeTrade(form), "Trade saved as pending.");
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
      action.api.approveNewTrade(form, overrideReason || undefined), "Trade approved.", confirmation);
    if (finished) {
      setChecklist({ id: finished.id, assets: finished.checklist.map((asset) => asset.playerSlug && !asset.playerName ?
        { ...asset, playerName: form.assets.find((item) => assetKey(item) === assetKey(asset))?.playerName } : asset) });
    }
  }

  if (checklist && !approvedTrade.error && (!approvedTrade.data || approvedTrade.data.status === "APPROVED")) return <Panel className="trade-print" title="Cards to swap" actions={
    <button className="action" type="button" onClick={() => window.print()}>Print checklist</button>}>
    <ul className="panel-pad grid gap-3">{checklist.assets.map((asset) => <li key={assetKey(asset)}>□ {assetName(asset)} · {asset.fromTeam} → {asset.toTeam}</li>)}</ul>
    <div className="panel-pad"><button className="action" type="button" onClick={onReset}>Start a new trade</button></div>
  </Panel>;

  return <>
    {status?.tradeDeadlinePassed && <div role="status" className="panel panel-pad border-loss text-loss">The trade deadline has passed. New trades are closed.</div>}
    <div className="cluster">
      <h2 className="text-[24px]">{selected ? `Trade #${selected.id} · ${words(selected.status)}` : "Trade builder"}</h2>
      {!selected && form.participants.length === 2 && <button type="button" className="action ml-auto" onClick={() =>
        setForm({ ...form, participants: [...form.participants, { team: "", signed: false }] })}>Add third team</button>}
    </div>
    <div className="trade-columns">
      {form.participants.map((item, index) => <TradeColumn key={index} names={names} item={item} position={index} participants={form.participants}
        assets={form.assets.filter((asset) => asset.fromTeam === item.team)} disabled={!!selected} canSign={open}
        onRemove={index === 2 && !selected ? () => {
          const removed = form.participants[2]!.team;
          setForm({ ...form, participants: form.participants.slice(0, 2), assets: form.assets.filter((asset) => asset.fromTeam !== removed && asset.toTeam !== removed) });
        } : undefined}
        onTeam={(team) => setParticipant(index, team)}
        onSign={(signed) => setForm({ ...form, participants: form.participants.map((item, position) => position === index ? { ...item, signed } : item) })}
        onAsset={(asset, checked) => {
          const rest = form.assets.filter((previous) => assetKey(previous) !== assetKey(asset));
          setForm({ ...form, assets: checked ? [...rest, asset] : rest });
        }} />)}
    </div>
    <Panel title="Paper agreement"><div className="panel-pad grid gap-3">
      <label className="form-label">Pick protections and JPD notes
        <textarea className="field" rows={2} value={form.notes ?? ""} disabled={!!selected} onChange={(event) => setForm({ ...form, notes: event.target.value })} />
      </label>
      {selected && <label className="form-label">Decision reason
        <input className="field" value={reason} onChange={(event) => setReason(event.target.value)} />
      </label>}
      {selected?.decisionNotes && <p className="text-muted">{selected.decisionNotes}</p>}
    </div></Panel>
    <div className="panel panel-pad trade-verdict grid gap-3">
      {action.error && <ErrorPanel error={action.error} />}
      {open && <>
        {complete ? <QueryView query={query} rows={2}>{(data) => data && <Validation result={data} />}</QueryView> : <p className="text-muted">Choose each participating team and add assets to preview league checks.</p>}
      </>}
      <div className="cluster">
        {open && <button className="action primary" type="button" disabled={!approve || action.busy} onClick={() => void approveTrade()}>{allowOverride ? "Override with reason" : "Approve trade"}</button>}
        {!selected && <button className="action" type="button" disabled={!complete || action.busy} onClick={() => void save()}>Save as pending</button>}
        {selected?.status === "PENDING" && <button className="action danger" type="button" disabled={action.busy} onClick={async () => {
          const next = await action.run(() => action.api.rejectTrade(selected.id, reason.trim()), "Trade rejected.", { title: "Reject this trade?", label: "Reject", danger: true });
          if (next) onSaved(next);
        }}>Reject trade</button>}
        {selected?.status === "APPROVED" && <button className="action danger" type="button" disabled={action.busy || !reason.trim()} onClick={async () => {
          const next = await action.run(() => action.api.revertTrade(selected.id, reason.trim()), "Trade reverted.", { title: "Revert the approved trade?", label: "Revert trade", danger: true });
          if (next) onSaved(next);
        }}>Revert trade</button>}
      </div>
    </div>
  </>;
}

export function TradesPage() {
  const [selected, setSelected] = useState<Trade>();
  const [reset, setReset] = useState(0);
  const [offset, setOffset] = useState(0);
  const { api } = useOfficeAction("trades", "trade-validation", "teams", "draft");
  const list = useOfficeQuery(`trades:${offset}`, (signal) => api.trades({ offset, limit: 20 }, signal), 0, "trades");
  const { names } = useTeams();
  function clear() { setSelected(undefined); setReset((value) => value + 1); }
  return <>
    <PageTitle title="Trades" detail="Review signed Joint Private Directives and the movement of player cards." actions={
      <button className="action" onClick={clear} type="button">New trade</button>} />
    <Panel title="Saved trades">
      <QueryView query={list} rows={2}>{({ trades, nextOffset }) => trades.length ? <div className="panel-pad cluster">
        {trades.map((trade) => <button type="button" className="action" aria-pressed={selected?.id === trade.id} key={trade.id} onClick={() => {
          setSelected(trade);
          setReset((value) => value + 1);
        }}>#{trade.id} · {trade.participants.map(({ team }) => team).join(" / ")} · {words(trade.status)}</button>)}
        {offset > 0 && <button type="button" className="action" onClick={() => setOffset(Math.max(0, offset - 20))}>Previous trades</button>}
        {nextOffset !== null && <button type="button" className="action" onClick={() => setOffset(nextOffset)}>Next trades</button>}
      </div> : <Empty>Trades appear here after the first paper agreement is entered.</Empty>}</QueryView>
    </Panel>
    <TradeEditor key={reset} names={names} selected={list.data?.trades.find(({ id }) => id === selected?.id) ?? selected} onSaved={setSelected} onReset={clear} />
  </>;
}
