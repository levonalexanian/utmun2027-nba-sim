import { useContext, useEffect, useEffectEvent, useLayoutEffect, useRef, useState } from "react";
import { OfficeShortcuts, ignoreShortcut, useOverview } from "./office-shell";
import { ApiError } from "../api/transport";
import type { PickRuling } from "../api/create-client";
import { words } from "../ui/format";
import type { OfficeDraft as Draft, Phase, Pick } from "../api/types";
import { DraftBoard, LotterySlots, numberedPicks, PickOrigin, pickOnClock } from "../public/draft-board";
import { OfficeQueryView } from "./query-view";
import { DataTable, Empty, ErrorPanel, PageTitle, Panel, TeamChip } from "../ui/ui";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";
import { OfficeTeamSelect, searchText, sentence } from "./fields";

function useDraftAction() {
  return useOfficeAction("draft", "teams", "trade-validation");
}

function Lottery({ draft, active }: { draft: Draft; active: boolean }) {
  const action = useDraftAction();
  const shortcuts = useContext(OfficeShortcuts);
  const lottery = draft.lottery;
  const totalWeight = lottery.teams.reduce((sum, item) => sum + item.weight, 0);
  const remaining = lottery.total - lottery.revealedCount;
  const reveal = () => action.run(async () => {
    try {
      return await action.api.revealLottery(draft.year, lottery.revealedCount);
    } catch (error) {
      if (error instanceof ApiError && error.status === 409) action.refresh(["draft"]);
      throw error;
    }
  }, `Lottery slot #${remaining} revealed.`, undefined, ["draft"]);

  const revealNext = useEffectEvent(() => { if (!action.busy) void reveal(); });
  useEffect(() => {
    if (!shortcuts || !active || !lottery.ran || remaining <= 0) return;
    function onKey(event: KeyboardEvent) {
      if (event.code !== "Space" || event.shiftKey || ignoreShortcut(event)) return;
      event.preventDefault();
      revealNext();
    }
    document.addEventListener("keydown", onKey);
    return () => document.removeEventListener("keydown", onKey);
  }, [shortcuts, active, lottery.ran, remaining]);

  return <Panel title="Draft lottery" actions={<span className="eyebrow">{lottery.revealedCount}/{lottery.total} slots revealed</span>}>
    <div className="panel-pad stack">
      {action.error && <ErrorPanel error={action.error} />}
      <div className="office-form-grid">
        <div className="panel">
          {lottery.teams.length ? <DataTable caption="Lottery odds" rows={lottery.teams} rowKey={(item) => item.team} columns={[
            { id: "team", label: "Team", pinned: true, cell: (item) => <TeamChip abbr={item.team} size={20} /> },
            { id: "weight", label: "Weight", numeric: true, cell: (item) => item.weight },
            { id: "odds", label: "First draw odds", numeric: true, cell: (item) => totalWeight ? `${(100 * item.weight / totalWeight).toFixed(1)}%` : "–" },
          ]} /> : <Empty>Lottery teams appear after postseason qualification is decided.</Empty>}
        </div>
        <div className="stack content-start">
          {!lottery.ran && active ? <form className="grid gap-3" onSubmit={(event) => {
            event.preventDefault();
            void action.run(() => action.api.runLottery(draft.year), "Lottery run recorded.", {
              title: "Run the draft lottery?", label: "Run lottery", detail: "The draw uses the season’s seed. The order remains private until each slot is revealed.",
            });
          }}>
            <button className="action primary justify-self-start" disabled={action.busy}>Run lottery</button>
          </form> : active && remaining > 0 && <button className="action primary justify-self-start" type="button" disabled={action.busy} onClick={() => void reveal()}>
            Reveal pick #{remaining}<span className="sr-only"> lottery slot</span> {shortcuts && <kbd aria-hidden="true" className="badge">Space</kbd>}
          </button>}
          <div className="panel"><LotterySlots lottery={lottery} /></div>
        </div>
      </div>
    </div>
  </Panel>;
}

const expansionSlots = [
  { team: "SEA", round: 1 }, { team: "LVJ", round: 1 }, { team: "SEA", round: 2 }, { team: "LVJ", round: 2 },
];

function DraftTools({ draft }: { draft: Draft }) {
  const action = useDraftAction();
  const [slots, setSlots] = useState<Record<string, string>>({});
  const pickNumbers = new Map(draft.picks.map((pick) => [`${pick.originalTeam}:${pick.round}`, pick.pickNumber]));
  const displayed = expansionSlots.map((slot) => {
    const key = `${slot.team}:${slot.round}`;
    return { ...slot, key, value: slots[key] ?? pickNumbers.get(key) ?? "" };
  });
  const latest = draft.actions[0];
  const target = latest && draft.picks.find((pick) => pick.id === latest.id);
  const reset = draft.actions.filter((event) => event.kind !== "DRAFT_PICK_RESOLVED" ||
    draft.picks.some((pick) => pick.id === event.id && pick.status === "FORFEITED"));
  const count = (kind: string) => reset.filter((event) => event.kind === kind).length;
  const overages = Object.entries(draft.caps).filter(([, cap]) => cap.room < 0 || cap.rosterCount > cap.rosterMax);
  const orderLocked = draft.picks.some((pick) => pick.status === "USED" || (pick.status === "FORFEITED" && pick.ownerTeam));
  return <Panel title="Draft controls">
    <div className="panel-pad stack">
      {action.error && <ErrorPanel error={action.error} />}
      {draft.year === 2026 && !orderLocked && <form className="grid gap-3" onSubmit={async (event) => {
        event.preventDefault();
        if (await action.run(() => action.api.draftOrder(displayed.map(({ team, round, value }) => ({
          team, round, pickNumber: Number(value),
        }))), "Expansion draft positions saved.", { title: "Apply expansion pick positions?", label: "Save pick order" })) setSlots({});
      }}>
        <div className="office-form-grid">{displayed.map(({ team, round, key, value }) => <label key={key} className="form-label">{team} · Round {round}
          <input className="field" type="number" required disabled={action.busy} min={round === 1 ? 1 : 33} max={round === 1 ? 32 : 64}
            value={value} onChange={(event) => setSlots({ ...slots, [key]: event.target.value })} />
        </label>)}</div>
        <button className="action justify-self-start" disabled={action.busy}>Save pick order</button>
      </form>}
      <div className="cluster">
        <button className="action" disabled={action.busy || !target} aria-describedby={target ? "undo-target" : undefined} type="button" onClick={() => void action.run(
          () => action.api.undoDraftPick(draft.year, latest.auditId), "Last draft action undone.", {
            title: "Undo the latest draft action?", label: "Undo pick",
            detail: `#${latest.auditId} · ${words(latest.kind)} · Pick ${target?.pickNumber ?? latest.id} · ${target?.ownerTeam ?? target?.originalTeam} · ${target?.playerName ?? target?.resolutionNotes ?? ""}`,
          },
        )}>Undo last pick</button>
        <button className="action danger" disabled={action.busy || !reset.length} type="button" onClick={() => void action.run(
          () => action.api.resetDraft("RESET", draft.year, reset.map(({ auditId }) => auditId)), "Draft reset.", {
            title: "Reset the draft?", phrase: "RESET", label: "Reset draft", danger: true,
            detail: `Reverse ${count("DRAFT_SELECTION")} selections, ${count("DRAFT_PICK_PASSED")} passes and ${count("DRAFT_PICK_RESOLVED")} forfeitures in ${draft.year}. Keep the assigned order and ownership rulings.`,
          },
        )}>Reset draft</button>
        {target && <span id="undo-target" className="text-muted">{words(latest.kind)} · Pick {target.pickNumber ?? latest.id} · #{latest.auditId}</span>}
      </div>
      {!!overages.length && <div className="text-loss">
        <p>Resolve before the regular season</p>
        {overages.map(([team, cap]) => <p key={team}>{team} · Roster {cap.rosterCount}/{cap.rosterMax} · Payroll {cap.used}/{cap.limit}</p>)}
      </div>}
    </div>
  </Panel>;
}

function ProspectPicker({ draft, rule, refocus }: { draft: Draft; refocus: () => void; rule: (pick: Pick, trigger: HTMLButtonElement) => void }) {
  const action = useDraftAction();
  const [search, setSearch] = useState("");
  const [prospectId, setProspect] = useState<number>();
  const [boost, setBoost] = useState(false);
  const clock = pickOnClock(draft);
  const cap = clock?.ownerTeam && draft.caps[clock.ownerTeam];
  const needle = searchText(search);
  const selectable = clock?.status === "AVAILABLE" && Boolean(clock.ownerTeam);
  const pool = draft.prospects.filter(({ player }) => searchText(player.name).includes(needle));
  const prospect = pool.find(({ id }) => id === prospectId);
  useEffect(() => { if (prospectId !== undefined && !prospect) setProspect(undefined); }, [prospect, prospectId]);
  return <Panel title="Prospect selection" actions={clock && <span className="badge current">{selectable ? `${clock.ownerTeam} on the clock` : "Unresolved pick on the clock"} · Pick {clock.pickNumber}</span>}>
    {!selectable ? <div className="panel-pad stack">
      {clock?.status === "UNRESOLVED" ? <>
        <p className="text-muted">Resolve the on-the-clock pick to continue the draft.</p>
        <a className="action justify-self-start" href={`#pick-ruling-${clock.id}`}>Go to pick ruling</a>
      </> : <Empty>Prospect selection opens when a team is on the clock.</Empty>}
    </div> : <form className="panel-pad stack" onSubmit={async (event) => {
      event.preventDefault();
      if (!clock?.ownerTeam || !cap || !prospect || action.busy) return;
      const owner = clock.ownerTeam;
      const payroll = cap.used + prospect.player.salaryCost;
      const count = cap.rosterCount + 1;
      const warning = payroll > cap.limit || count > cap.rosterMax ? " Over limit. Resolve before the regular season." : "";
      const selection = clock.ownerTeam + " selected " + prospect.player.name;
      const result = await action.run(() => action.api.draftPick(clock.id, prospect.id, boost, owner, clock.pickNumber), sentence(selection), {
        title: `Select ${prospect.player.name}?`, label: "Confirm pick", detail: `Pick ${clock.pickNumber} · ${owner}${boost ? " · Morale boost" : ""} · Cost ${prospect.player.salaryCost} · Payroll ${payroll}/${cap.limit} · Roster ${count}/${cap.rosterMax}.${warning}`,
      });
      if (result) {
        setProspect(undefined);
        setBoost(false);
        setSearch("");
        refocus();
      }
    }}>
      {action.error && <ErrorPanel error={action.error} />}
      <label className="form-label">Find a prospect<input className="field" type="search" data-office-search disabled={action.busy} value={search} onChange={(event) => setSearch(event.target.value)} onKeyDown={(event) => {
        if (event.key === "Enter") event.preventDefault();
      }} /></label>
      {pool.length ? <div className="office-scroll-list divide-y divide-line">{pool.map((item) => <button key={item.id} type="button" className="pool-player"
        aria-describedby={`cost-${item.id}`} aria-pressed={prospectId === item.id} disabled={action.busy} onClick={() => setProspect(item.id)} onKeyDown={(event) => {
          if (event.key === "Enter" && prospect?.id === item.id && clock) {
            event.preventDefault();
            event.currentTarget.form?.requestSubmit();
          }
        }}><span className="eyebrow">#{item.scoutingRank}</span><span>{item.player.name}</span><span id={`cost-${item.id}`} className="ml-auto text-muted" aria-hidden="true">Cost {item.player.salaryCost}</span><span className="badge">{item.player.position}</span></button>)}</div> :
        <Empty>There are no remaining prospects matching this search.</Empty>}
      <div className="cluster">
        <label className="action"><input type="checkbox" className="accent-accent" checked={boost} disabled={action.busy} onChange={(event) => setBoost(event.target.checked)} />Morale boost</label>
        <button className="action primary" disabled={action.busy || !clock || !cap || !prospect}>{prospect ? `Select ${prospect.player.name}` : "Select prospect"}</button>
        <button className="action" type="button" disabled={action.busy} onClick={(event) => clock && rule(clock, event.currentTarget)}>Pass pick</button>
      </div>
    </form>}
  </Panel>;
}

function PickResolution({ draft, pick, close }: { draft: Draft; pick: Pick; close: (saved: boolean) => void }) {
  const action = useDraftAction();
  const [ownerTeam, setTeam] = useState(pick.ownerTeam ?? "");
  const pass = pick.status === "AVAILABLE";
  const [forfeit, setForfeit] = useState(pass);
  const [reason, setReason] = useState("");
  const editor = useRef<HTMLInputElement>(null);
  useLayoutEffect(() => { editor.current?.focus(); }, []);
  const label = pass ? "Pass pick" : "Resolve pick";
  return <Panel title={`${label} ${pick.pickNumber ?? pick.id}`} actions={<button className="action" type="button" disabled={action.busy} onClick={() => close(false)}>Cancel edit</button>}>
    <form className="panel-pad stack" onSubmit={async (event) => {
      event.preventDefault();
      if (action.busy || !reason.trim() || (!forfeit && !ownerTeam)) return;
      const note = reason.trim();
      const expected = { expectedOwnerTeam: pick.ownerTeam, expectedPickNumber: pick.pickNumber, reason: note };
      if (pass && !pick.ownerTeam) return;
      const ruling: PickRuling = pass && pick.ownerTeam
        ? { ...expected, expectedStatus: "AVAILABLE", expectedOwnerTeam: pick.ownerTeam, status: "FORFEITED" }
        : forfeit ? { ...expected, expectedStatus: "UNRESOLVED", status: "FORFEITED" }
        : { ...expected, expectedStatus: "UNRESOLVED", status: "AVAILABLE", ownerTeam };
      if (await action.run(() => action.api.resolvePick(pick.id, ruling), pass ? "Draft pick passed." : "Draft pick resolved.", {
        detail: `Pick ${pick.pickNumber ?? pick.id} · ${pick.originalTeam} · ${pass ? pick.ownerTeam + " passes" : forfeit ? "Forfeit" : "Assign to " + ownerTeam}. Public reason · ${note}`,
        title: pass ? "Pass the on-the-clock pick?" : "Apply this pick ruling?", label,
      })) close(true);
    }}>
      {action.error && <ErrorPanel error={action.error} />}
      <PickOrigin pick={pick} round={numberedPicks(draft.picks).filter((item) => item.round === pick.round)} />
      {pick.protectionNotes && <p className="free-text">{pick.protectionNotes}</p>}
      {!pass && <div className="cluster items-end">
        <label className="form-label">Status<select className="field" disabled={action.busy} value={forfeit ? "FORFEITED" : "AVAILABLE"} onChange={(event) => setForfeit(event.target.value === "FORFEITED")}>
          <option value="AVAILABLE">Available</option><option value="FORFEITED">Forfeited</option>
        </select></label>
        {!forfeit && <OfficeTeamSelect label="Owner" value={ownerTeam} onChange={setTeam} all="Choose a team" />}
      </div>}
      <p className="text-muted" id="ruling-visibility">The reason will appear in the public transaction feed.</p>
      <label className="form-label">Reason<input aria-describedby="ruling-visibility" ref={editor} className="field" required disabled={action.busy} value={reason} onChange={(event) => setReason(event.target.value)} /></label>
      <button className="action primary justify-self-start" disabled={action.busy || !reason.trim() || (!forfeit && !ownerTeam)}>{label}</button>
    </form>
  </Panel>;
}

function pickKey(pick?: Pick) {
  return pick && [pick.id, pick.status, pick.pickNumber, pick.ownerTeam].join(":");
}

function DraftWorkspace({ draft, phase, ready }: { draft: Draft; phase: Phase; ready: boolean }) {
  const [editId, setEdit] = useState<number>();
  const trigger = useRef<HTMLButtonElement>(null);
  const heading = useRef<HTMLHeadingElement>(null);
  const { busy } = useOffice();
  const focusSearch = useRef(false);
  const clock = pickOnClock(draft);
  useEffect(() => {
    if (focusSearch.current && ready && !busy) {
      focusSearch.current = false;
      document.querySelector<HTMLInputElement>("[data-office-search]")?.focus();
    }
  }, [ready, busy, clock?.id]);
  const active = phase === "DRAFT";
  const unresolved = draft.picks.filter(({ status }) => status === "UNRESOLVED");
  const edit = active ? draft.picks.find((pick) => pick.id === editId &&
    (pick.status === "UNRESOLVED" || (pick.status === "AVAILABLE" && pick.id === draft.onTheClock))) : undefined;
  function focusBoard() {
    if (trigger.current?.isConnected && !trigger.current.disabled) trigger.current.focus();
    else heading.current?.focus();
  }
  useEffect(() => {
    if (editId !== undefined && !edit) {
      setEdit(undefined);
      focusBoard();
    }
  }, [edit, editId]);
  function rule(pick: Pick, button: HTMLButtonElement) {
    trigger.current = button;
    setEdit(pick.id);
  }
  return <fieldset className="stack min-w-0" disabled={!ready || busy}>
    {draft.year !== 2026 && !active && <Lottery draft={draft} active={ready && phase === "DRAFT_LOTTERY"} />}
    {active && <>
      <DraftTools draft={draft} />
      <ProspectPicker key={pickKey(clock)} draft={draft} rule={rule} refocus={() => { focusSearch.current = true; }} />
      {!!unresolved.length && <Panel title="Pick rulings"><div className="panel-pad cluster">
        {unresolved.map((pick) => <button key={pick.id} id={`pick-ruling-${pick.id}`} className="action" type="button"
          aria-pressed={pick.id === editId} onClick={(event) => rule(pick, event.currentTarget)}>
          Edit pick {pick.pickNumber ?? pick.id}, {pick.ownerTeam ?? pick.originalTeam}
        </button>)}
      </div></Panel>}
    </>}
    {edit && <PickResolution key={pickKey(edit)} draft={draft} pick={edit} close={(saved) => {
      setEdit((id) => id === edit.id ? undefined : id);
      if (saved) heading.current?.focus();
      else focusBoard();
    }} />}
    {active && draft.year !== 2026 && <details className="panel panel-pad">
      <summary>Completed lottery</summary><Lottery draft={draft} active={false} />
    </details>}
    <h2 ref={heading} tabIndex={-1}>Draft board</h2>
    <DraftBoard draft={draft} selected={edit?.id} />
  </fieldset>;
}

export function OfficeDraftPage() {
  const { api } = useOffice();
  const query = useOfficeQuery("office-draft", api.draft, 5000, "draft");
  const overview = useOverview();
  const mismatch = Boolean(query.data && overview.data && query.data.year !== overview.data.status.seasonYear);
  useEffect(() => {
    if (mismatch) { query.retry(); overview.retry(); }
  }, [mismatch, query.retry, overview.retry]);
  return <>
    <PageTitle title="Draft" detail="Run the draw, reveal lottery slots, and enter selections." />
    <OfficeQueryView query={overview}>{({ status }) => <OfficeQueryView query={query}>{(draft) =>
      mismatch ? <p role="status">Refreshing the draft for the current season…</p> : <DraftWorkspace key={draft.year} draft={draft} phase={status.phase} ready={!query.error && !overview.error && !query.refreshing && !overview.refreshing} />}</OfficeQueryView>}</OfficeQueryView>
  </>;
}
