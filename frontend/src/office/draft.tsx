import { useEffect, useEffectEvent, useLayoutEffect, useRef, useState } from "react";
import type { Draft, Phase, Pick } from "../api/types";
import type { PickRuling } from "../api/create-client";
import { DraftBoard, LotterySlots, pickOnClock } from "../public/draft-board";
import { OfficeQueryView } from "./query-view";
import { DataTable, Empty, ErrorPanel, PageTitle, Panel, TeamChip } from "../ui/ui";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";
import { OfficeTeamSelect, searchText, sentence } from "./fields";

function Lottery({ draft, active }: { draft: Draft; active: boolean }) {
  const action = useOfficeAction("draft", "teams", "trade-validation");
  const lottery = draft.lottery;
  const totalWeight = lottery.teams.reduce((sum, item) => sum + item.weight, 0);
  const remaining = lottery.total - lottery.revealedCount;
  const reveal = () => action.run(() => action.api.revealLottery(draft.year, lottery.revealedCount), "Lottery slot revealed.", undefined, ["draft"]);

  const revealNext = useEffectEvent(() => { if (!action.busy) void reveal(); });
  useEffect(() => {
    if (!active || !lottery.ran || remaining <= 0) return;
    function onKey(event: KeyboardEvent) {
      if (event.code !== "Space" || event.repeat || event.defaultPrevented || event.isComposing || event.altKey ||
          event.ctrlKey || event.metaKey || event.shiftKey || document.querySelector("dialog[open]") ||
          (event.target instanceof Element && event.target.closest("input, textarea, select, button, a, summary, [contenteditable], [role]"))) return;
      event.preventDefault();
      revealNext();
    }
    document.addEventListener("keydown", onKey);
    return () => document.removeEventListener("keydown", onKey);
  }, [active, lottery.ran, remaining]);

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
            void action.run(action.api.runLottery, "Lottery run recorded.", {
              title: "Run the draft lottery?", label: "Run lottery", detail: "The draw uses the season’s seed. The order remains private until each slot is revealed.",
            });
          }}>
            <button className="action primary justify-self-start" disabled={action.busy}>Run lottery</button>
          </form> : active && remaining > 0 && <button className="action primary justify-self-start" type="button" disabled={action.busy} onClick={() => void reveal()}>
            Reveal pick #{remaining}<span className="sr-only"> lottery slot</span> <kbd aria-hidden="true" className="badge">Space</kbd>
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
  const action = useOfficeAction("draft", "teams", "trade-validation");
  const [slots, setSlots] = useState<Record<string, string>>({});
  const pickNumbers = new Map(draft.picks.map((pick) => [`${pick.originalTeam}:${pick.round}`, pick.pickNumber]));
  const displayed = expansionSlots.map((slot) => {
    const key = `${slot.team}:${slot.round}`;
    return { ...slot, key, value: slots[key] ?? pickNumbers.get(key) ?? "" };
  });
  const decided = draft.picks.some((pick) => pick.status === "USED" || pick.status === "FORFEITED");
  const actionable = decided || draft.picks.some((pick) => pick.status === "AVAILABLE" && pick.resolutionNotes);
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
        <button className="action" disabled={action.busy || !actionable} type="button" onClick={() => void action.run(
          action.api.undoDraftPick, "Last draft action undone.", { title: "Undo the latest draft action?", label: "Undo pick" },
        )}>Undo last pick</button>
        <button className="action danger" disabled={action.busy || !decided} type="button" onClick={() => void action.run(
          () => action.api.resetDraft("RESET"), "Draft reset.", { title: "Reset the draft?", phrase: "RESET", label: "Reset draft", danger: true },
        )}>Reset draft</button>
      </div>
    </div>
  </Panel>;
}

function ProspectPicker({ draft, rule }: { draft: Draft; rule: (pick: Pick, trigger: HTMLButtonElement) => void }) {
  const action = useOfficeAction("draft", "teams", "trade-validation");
  const [search, setSearch] = useState("");
  const [prospectId, setProspect] = useState<number>();
  const [boost, setBoost] = useState(false);
  const clock = pickOnClock(draft);
  const prospect = draft.prospects.find(({ id }) => id === prospectId);
  const selectable = clock?.status === "AVAILABLE" && Boolean(clock.ownerTeam);
  const pool = draft.prospects.filter(({ player }) => searchText(player.name).includes(searchText(search)));
  useEffect(() => { if (prospectId !== undefined && !prospect) setProspect(undefined); }, [prospect, prospectId]);
  return <Panel title="Prospect selection" actions={clock && <span className="badge current">{selectable ? `${clock.ownerTeam} on the clock` : "Unresolved pick on the clock"} · Pick {clock.pickNumber}</span>}>
    {!selectable ? <div className="panel-pad stack">
      {clock?.status === "UNRESOLVED" ? <>
        <p className="text-muted">Resolve the on-the-clock pick to continue the draft.</p>
        <a className="action justify-self-start" href={`#pick-ruling-${clock.id}`}>Go to pick ruling</a>
      </> : <Empty>Prospect selection opens when a team is on the clock.</Empty>}
    </div> : <form className="panel-pad stack" onSubmit={async (event) => {
      event.preventDefault();
      if (!clock?.ownerTeam || !prospect || action.busy) return;
      const owner = clock.ownerTeam;
      const selection = clock.ownerTeam + " selected " + prospect.player.name;
      const result = await action.run(() => action.api.draftPick(clock.id, prospect.id, boost, owner), sentence(selection), {
        title: `Select ${prospect.player.name}?`, label: "Confirm pick", detail: `Pick ${clock.pickNumber} · ${clock.ownerTeam}${boost ? " · Morale boost" : ""}`,
      }, ["draft"]);
      if (result) {
        setProspect(undefined);
        setBoost(false);
      }
    }}>
      {action.error && <ErrorPanel error={action.error} />}
      <label className="form-label">Find a prospect<input className="field" type="search" data-office-search disabled={action.busy} value={search} onChange={(event) => setSearch(event.target.value)} onKeyDown={(event) => {
        if (event.key === "Enter" && !prospect) event.preventDefault();
      }} /></label>
      {pool.length ? <div className="office-scroll-list divide-y divide-line">{pool.map((item) => <button key={item.id} type="button" className="pool-player"
        aria-pressed={prospectId === item.id} disabled={action.busy} onClick={() => setProspect(item.id)} onKeyDown={(event) => {
          if (event.key === "Enter" && prospect?.id === item.id && clock) {
            event.preventDefault();
            event.currentTarget.form?.requestSubmit();
          }
        }}><span className="eyebrow">#{item.scoutingRank}</span><span>{item.player.name}</span><span className="badge ml-auto">{item.player.position}</span></button>)}</div> :
        <Empty>There are no remaining prospects matching this search.</Empty>}
      <div className="cluster">
        <label className="action"><input type="checkbox" className="accent-accent" checked={boost} disabled={action.busy} onChange={(event) => setBoost(event.target.checked)} />Morale boost</label>
        <button className="action primary" disabled={action.busy || !clock || !prospect}>{prospect ? `Select ${prospect.player.name}` : "Select prospect"}</button>
        <button className="action" type="button" disabled={action.busy} onClick={(event) => clock && rule(clock, event.currentTarget)}>Pass pick</button>
      </div>
    </form>}
  </Panel>;
}

function PickResolution({ pick, close }: { pick: Pick; close: (saved: boolean) => void }) {
  const action = useOfficeAction("draft", "teams", "trade-validation");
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
      const ruling: PickRuling = pass && pick.ownerTeam
        ? { expectedStatus: "AVAILABLE", expectedOwnerTeam: pick.ownerTeam, status: "FORFEITED", reason: note }
        : forfeit ? { expectedStatus: "UNRESOLVED", status: "FORFEITED", reason: note }
        : { expectedStatus: "UNRESOLVED", status: "AVAILABLE", ownerTeam, reason: note };
      if (await action.run(() => action.api.resolvePick(pick.id, ruling), pass ? "Draft pick passed." : "Draft pick resolved.", {
        title: pass ? "Pass the on-the-clock pick?" : "Apply this pick ruling?", label,
      }, ["draft"])) close(true);
    }}>
      {action.error && <ErrorPanel error={action.error} />}
      {!pass && <div className="cluster items-end">
        <label className="form-label">Status<select className="field" disabled={action.busy} value={forfeit ? "FORFEITED" : "AVAILABLE"} onChange={(event) => setForfeit(event.target.value === "FORFEITED")}>
          <option value="AVAILABLE">Available</option><option value="FORFEITED">Forfeited</option>
        </select></label>
        {!forfeit && <OfficeTeamSelect label="Owner" value={ownerTeam} onChange={setTeam} all="Choose a team" />}
      </div>}
      <label className="form-label">Reason<input ref={editor} className="field" required disabled={action.busy} value={reason} onChange={(event) => setReason(event.target.value)} /></label>
      <button className="action primary justify-self-start" disabled={action.busy || !reason.trim() || (!forfeit && !ownerTeam)}>{label}</button>
    </form>
  </Panel>;
}

function DraftWorkspace({ draft, phase, ready }: { draft: Draft; phase: Phase; ready: boolean }) {
  const [editId, setEdit] = useState<number>();
  const trigger = useRef<HTMLButtonElement>(null);
  const heading = useRef<HTMLHeadingElement>(null);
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
  return <fieldset className="stack min-w-0" disabled={!ready}>
    {draft.year !== 2026 && <Lottery draft={draft} active={ready && phase === "DRAFT_LOTTERY"} />}
    {active && <>
      <DraftTools draft={draft} />
      <ProspectPicker draft={draft} rule={rule} />
      {!!unresolved.length && <Panel title="Pick rulings"><div className="panel-pad cluster">
        {unresolved.map((pick) => <button key={pick.id} id={`pick-ruling-${pick.id}`} className="action" type="button"
          aria-pressed={pick.id === editId} onClick={(event) => rule(pick, event.currentTarget)}>
          Edit pick {pick.pickNumber ?? pick.id}, {pick.ownerTeam ?? pick.originalTeam}
        </button>)}
      </div></Panel>}
    </>}
    {edit && <PickResolution key={`${edit.id}-${edit.status}-${edit.ownerTeam}`} pick={edit} close={(saved) => {
      setEdit(undefined);
      if (saved) heading.current?.focus();
      else focusBoard();
    }} />}
    <h2 ref={heading} tabIndex={-1}>Draft board</h2>
    <DraftBoard draft={draft} selected={edit?.id} />
  </fieldset>;
}

export function OfficeDraftPage() {
  const { api } = useOffice();
  const query = useOfficeQuery("office-draft", api.draft, 5000, "draft");
  const overview = useOfficeQuery("office-draft-overview", api.overview, 15_000);
  return <>
    <PageTitle title="Draft" detail="Run the draw, reveal lottery slots, and enter selections." />
    <OfficeQueryView query={overview}>{({ status }) => <OfficeQueryView query={query}>{(draft) =>
      <DraftWorkspace key={draft.year} draft={draft} phase={status.phase} ready={!query.error && !overview.error && !query.refreshing && !overview.refreshing} />}</OfficeQueryView>}</OfficeQueryView>
  </>;
}
