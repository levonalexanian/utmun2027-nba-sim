import { useState } from "react";
import { api } from "../api/client";
import type { Trade, TradeAsset, TradeRequest, TradeValidation } from "../api/types";
import { useQuery } from "../api/use-query";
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
  return asset.playerSlug ? words(asset.playerSlug.replaceAll("-", "_")) : `Pick asset #${asset.pickId}`;
}

function TradeColumn({ names, item, position, participants, assets, disabled, onTeam, onSign, onAsset, onRemove }: {
  names: Record<string, string>; item: TradeRequest["participants"][number]; position: number;
  participants: TradeRequest["participants"]; assets: TradeAsset[]; disabled: boolean;
  onTeam: (team: string) => void; onSign: (signed: boolean) => void; onAsset: (asset: TradeAsset, selected: boolean) => void; onRemove?: () => void;
}) {
  const query = useOfficeQuery(`trade-team:${item.team}`, (signal) => item.team ? api.team(item.team, signal) : Promise.resolve(null));
  const destinations = participants.filter(({ team }) => team && team !== item.team).map(({ team }) => team);
  const choices = Object.fromEntries(Object.entries(names).filter(([team]) => team === item.team || !participants.some((item) => item.team === team)));
  function checklist(asset: TradeAsset, label: React.ReactNode) {
    const selected = assets.find((item) => assetKey(item) === assetKey(asset));
    return <li className="grid gap-1 border-t border-line py-1" key={assetKey(asset)}>
      <label className="flex min-h-11 items-center gap-2">
        <input type="checkbox" checked={!!selected} className="accent-accent" disabled={disabled || !destinations.length}
          onChange={(event) => onAsset(asset, event.target.checked)} />
        <span>{label}</span>
      </label>
      {selected && destinations.length > 1 && <label className="form-label ml-5">Send {assetName(asset)} to
        <select className="field" value={selected.toTeam} disabled={disabled} onChange={(event) => onAsset({ ...selected, toTeam: event.target.value }, true)}>
          {destinations.map((team) => <option key={team}>{team}</option>)}
        </select></label>}
    </li>;
  }
  return <Panel title={item.team || `Team ${position + 1}`} actions={onRemove && <button className="action" type="button" onClick={onRemove}>Remove team</button>}>
    <div className="panel-pad grid gap-3">
      {!disabled && <TeamSelect names={choices} value={item.team} onChange={onTeam} label={`Team ${position + 1}`} all="Choose a team" />}
      <label className="flex min-h-11 items-center gap-2">
        <input type="checkbox" className="accent-accent" checked={item.signed} disabled={!item.team}
          onChange={(event) => onSign(event.target.checked)} /> JPD signature recorded
      </label>
      <QueryView query={query} rows={4}>{(data) => data && <>
        <details open><summary className="min-h-9 py-1 font-semibold">Roster · {data.roster.length}</summary>
          <ul className="trade-assets">{data.roster.map((player) => checklist({ fromTeam: item.team, toTeam: destinations[0] ?? "", playerSlug: player.slug }, <>
            {player.name}<span className="ml-1 text-muted">{player.salaryCost} cost</span>
          </>))}</ul>
        </details>
        <details><summary className="min-h-9 py-1 font-semibold">Draft picks · {data.picks.length}</summary>
          <ul className="trade-assets">{data.picks.filter((pick) => pick.status !== "USED" && pick.status !== "FORFEITED")
            .map((pick) => checklist({ fromTeam: item.team, toTeam: destinations[0] ?? "", pickId: pick.id }, <PickDescription pick={pick} />))}</ul>
        </details>
      </>}</QueryView>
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
        <span className={over ? "text-loss" : ""}>Cap {team.capBefore} → {team.capAfter} / {team.salaryCap}</span>
        <span className={invalid ? "text-loss" : ""}>Roster {team.rosterBefore} → {team.rosterAfter}</span>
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
  const [overrideReason, setOverrideReason] = useState("");
  const [checklist, setChecklist] = useState<TradeAsset[]>();
  const { status } = useLeagueStatus();
  const action = useOfficeAction();
  const open = !selected || selected.status === "PENDING";
  const complete = form.participants.every(({ team }) => team) && form.assets.length > 0;
  const query = useQuery(`trade-validation:${JSON.stringify(form)}`, (signal) =>
    open && complete ? action.api.validateTrade(form, signal) : Promise.resolve(null));
  const verdict = query.data;
  const allSigned = form.participants.every(({ signed }) => signed);
  const allowOverride = Boolean(verdict?.issues.length && verdict.issues.every((issue) => issue.overridable));
  const approve = allSigned && ((verdict?.valid && !status?.tradeDeadlinePassed) || (allowOverride && overrideReason.trim() !== ""));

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
      detail: allowOverride ? overrideReason : "The listed players and picks will move to their destination teams.",
      label: allowOverride ? "Approve with override" : "Approve trade",
    };
    const signatures = form.participants.filter(({ signed }) => signed).map(({ team }) => team);
    const finished = await action.perform(async () => {
      let id = selected?.id;
      if (!id) {
        const pending = await action.api.proposeTrade(form);
        id = pending.data.id;
        action.changed(pending, "Trade saved as pending.");
        onSaved(pending.data);
      }
      return action.api.approveTrade(id, signatures, allowOverride ? overrideReason.trim() : undefined);
    }, confirmation);
    if (finished) {
      action.changed(finished, "Trade approved.");
      setChecklist(finished.data.checklist);
    }
  }

  if (checklist) return <Panel className="trade-print" title="Cards to swap" actions={
    <button className="action" type="button" onClick={() => window.print()}>Print checklist</button>}>
    <ul className="panel-pad grid gap-3">{checklist.map((asset) => <li key={assetKey(asset)}>□ {assetName(asset)} · {asset.fromTeam} → {asset.toTeam}</li>)}</ul>
    <div className="panel-pad"><button className="action" type="button" onClick={onReset}>Start a new trade</button></div>
  </Panel>;

  return <>
    {status?.tradeDeadlinePassed && <div role="status" className="panel panel-pad border-loss text-loss">The trade deadline has passed. Approval requires a server-authorized override.</div>}
    <div className="cluster">
      <h2 className="text-[24px]">{selected ? `Trade #${selected.id} · ${words(selected.status)}` : "Trade builder"}</h2>
      {!selected && form.participants.length === 2 && <button type="button" className="action ml-auto" onClick={() =>
        setForm({ ...form, participants: [...form.participants, { team: "", signed: false }] })}>Add third team</button>}
    </div>
    <div className="trade-columns">
      {form.participants.map((item, index) => <TradeColumn key={index} names={names} item={item} position={index} participants={form.participants}
        assets={form.assets.filter((asset) => asset.fromTeam === item.team)} disabled={!!selected}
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
        <textarea className="field" rows={2} value={form.notes} disabled={!!selected} onChange={(event) => setForm({ ...form, notes: event.target.value })} />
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
        {allowOverride && <label className="form-label">Override reason<input className="field" value={overrideReason} onChange={(event) => setOverrideReason(event.target.value)} /></label>}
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
  const { api } = useOfficeAction();
  const list = useOfficeQuery(`trades:${offset}`, (signal) => api.trades({ offset, limit: 20 }, signal));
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
    <TradeEditor key={reset} names={names} selected={selected} onSaved={setSelected} onReset={clear} />
  </>;
}
