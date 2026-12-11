import { useEffect, useState } from "react";
import type { Draft, Pick, Prospect } from "../api/types";
import { DraftBoard, LotterySlots, pickOnClock } from "../public/draft";
import { useTeams } from "../public/competition";
import { TeamSelect } from "../public/components";
import { QueryView } from "../ui/query-view";
import { DataTable, Empty, ErrorPanel, PageTitle, Panel, TeamChip } from "../ui/ui";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";

function Lottery({ draft }: { draft: Draft }) {
  const action = useOfficeAction("draft", "teams", "trade-validation");
  const lottery = draft.lottery;
  const totalWeight = lottery.teams.reduce((sum, item) => sum + item.weight, 0);
  const remaining = lottery.total - lottery.revealedCount;
  const reveal = () => action.run(action.api.revealLottery, "Lottery slot revealed.");

  useEffect(() => {
    if (!lottery.ran || remaining <= 0) return;
    function onKey(event: KeyboardEvent) {
      if (event.code !== "Space" || event.repeat || document.querySelector("dialog[open]") ||
          (event.target instanceof HTMLElement && event.target.closest("input, textarea, select, button, a, summary"))) return;
      event.preventDefault();
      void reveal();
    }
    document.addEventListener("keydown", onKey);
    return () => document.removeEventListener("keydown", onKey);
  });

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
          {!lottery.ran ? <form className="grid gap-3" onSubmit={(event) => {
            event.preventDefault();
            void action.run(action.api.runLottery, "Lottery run recorded.", {
              title: "Run the draft lottery?", label: "Run lottery", detail: "The draw uses the season’s seed. The order remains private until each slot is revealed.",
            });
          }}>
            <button className="action primary justify-self-start" disabled={action.busy}>Run lottery</button>
          </form> : remaining > 0 && <button className="action primary justify-self-start" type="button" disabled={action.busy} onClick={() => void reveal()}>
            Reveal pick #{remaining} <kbd className="badge">Space</kbd>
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
  return <Panel title="Draft controls">
    <div className="panel-pad stack">
      {action.error && <ErrorPanel error={action.error} />}
      {draft.year === 2026 && <form className="grid gap-3" onSubmit={async (event) => {
        event.preventDefault();
        if (await action.run(() => action.api.draftOrder(expansionSlots.map((slot) => ({
          ...slot, pickNumber: Number(slots[`${slot.team}:${slot.round}`] ?? draft.picks.find((pick) => pick.originalTeam === slot.team && pick.round === slot.round)?.pickNumber),
        }))), "Expansion draft positions saved.", { title: "Apply expansion pick positions?", label: "Save pick order" })) setSlots({});
      }}>
        <div className="office-form-grid">{expansionSlots.map(({ team, round }) => {
          const key = `${team}:${round}`;
          const current = draft.picks.find((pick) => pick.originalTeam === team && pick.round === round)?.pickNumber;
          return <label key={key} className="form-label">{team} · Round {round}
            <input className="field" type="number" required min={round === 1 ? 1 : 33} max={round === 1 ? 32 : 64}
              value={slots[key] ?? current ?? ""} onChange={(event) => setSlots({ ...slots, [key]: event.target.value })} />
          </label>;
        })}</div>
        <button className="action justify-self-start" disabled={action.busy}>Save pick order</button>
      </form>}
      <div className="cluster">
        <button className="action" disabled={action.busy || !draft.picks.some((pick) => pick.status === "USED")} type="button" onClick={() => void action.run(
          action.api.undoDraftPick, "Last draft pick undone.", { title: "Undo the latest selection?", label: "Undo pick" },
        )}>Undo last pick</button>
        <button className="action danger" disabled={action.busy} type="button" onClick={() => void action.run(
          () => action.api.resetDraft("RESET"), "Draft reset.", { title: "Reset the draft?", phrase: "RESET", label: "Reset draft", danger: true },
        )}>Reset draft</button>
      </div>
    </div>
  </Panel>;
}

function ProspectPicker({ draft }: { draft: Draft }) {
  const action = useOfficeAction("draft", "teams", "trade-validation");
  const [search, setSearch] = useState("");
  const [prospect, setProspect] = useState<Prospect>();
  const [boost, setBoost] = useState(false);
  const clock = pickOnClock(draft);
  const pool = draft.prospects.filter(({ player }) => player.name.toLowerCase().includes(search.trim().toLowerCase()));
  return <Panel title="Prospect selection" actions={clock && <span className="badge current">{clock.ownerTeam} on the clock · Pick {clock.pickNumber}</span>}>
    <form className="panel-pad stack" onSubmit={async (event) => {
      event.preventDefault();
      if (!clock || !prospect) return;
      const selection = clock.ownerTeam + " selected " + prospect.player.name;
      const result = await action.run(() => action.api.draftPick(clock.id, prospect.id, boost), selection.endsWith(".") ? selection : selection + ".", {
        title: `Select ${prospect.player.name}?`, label: "Confirm pick", detail: `Pick ${clock.pickNumber} · ${clock.ownerTeam}${boost ? " · Morale boost" : ""}`,
      });
      if (result) {
        setProspect(undefined);
        setBoost(false);
      }
    }}>
      {action.error && <ErrorPanel error={action.error} />}
      <label className="form-label">Find a prospect<input className="field" type="search" data-office-search value={search} onChange={(event) => setSearch(event.target.value)} onKeyDown={(event) => {
        if (event.key === "Enter" && !prospect) event.preventDefault();
      }} /></label>
      {pool.length ? <div className="office-scroll-list divide-y divide-line">{pool.map((item) => <button key={item.id} type="button" className="pool-player"
        aria-pressed={prospect?.id === item.id} onClick={() => setProspect(item)} onKeyDown={(event) => {
          if (event.key === "Enter" && prospect?.id === item.id && clock) {
            event.preventDefault();
            event.currentTarget.form?.requestSubmit();
          }
        }}><span className="eyebrow">#{item.scoutingRank}</span><span>{item.player.name}</span><span className="badge ml-auto">{item.player.position}</span></button>)}</div> :
        <Empty>There are no remaining prospects matching this search.</Empty>}
      <div className="cluster">
        <label className="action"><input type="checkbox" className="accent-accent" checked={boost} onChange={(event) => setBoost(event.target.checked)} />Morale boost</label>
        <button className="action primary" disabled={action.busy || !clock || !prospect}>{prospect ? `Select ${prospect.player.name}` : "Select prospect"}</button>
      </div>
    </form>
  </Panel>;
}

function PickResolution({ pick, close }: { pick: Pick; close: () => void }) {
  const action = useOfficeAction("draft", "teams", "trade-validation");
  const { names } = useTeams();
  const [ownerTeam, setTeam] = useState(pick.ownerTeam ?? "");
  const [status, setStatus] = useState(pick.status === "FORFEITED" ? "FORFEITED" : "AVAILABLE");
  const [reason, setReason] = useState("");
  return <Panel className="draft-edit-anchor" title={`Resolve pick ${pick.pickNumber ?? pick.id}`} actions={<button className="action" type="button" onClick={close}>Cancel edit</button>}>
    <form className="panel-pad stack" onSubmit={async (event) => {
      event.preventDefault();
      if (await action.run(() => action.api.resolvePick(pick.id, { ownerTeam: status === "AVAILABLE" ? ownerTeam : null, status, reason: reason.trim() }),
        "Draft pick resolved.", { title: "Apply this pick ruling?", label: "Resolve pick" })) close();
    }}>
      {action.error && <ErrorPanel error={action.error} />}
      <div className="cluster items-end">
        <label className="form-label">Status<select className="field" value={status} onChange={(event) => setStatus(event.target.value)}>
          <option value="AVAILABLE">Available</option><option value="FORFEITED">Forfeited</option>
        </select></label>
        {status === "AVAILABLE" && <TeamSelect names={names} label="Owner" value={ownerTeam} onChange={setTeam} all="Choose a team" />}
      </div>
      <label className="form-label">Reason<input className="field" required value={reason} onChange={(event) => setReason(event.target.value)} /></label>
      <button className="action primary justify-self-start" disabled={action.busy || !reason.trim() || (status === "AVAILABLE" && !ownerTeam)}>Resolve pick</button>
    </form>
  </Panel>;
}

export function OfficeDraftPage() {
  const { api } = useOffice();
  const query = useOfficeQuery("office-draft", api.draft, 0, "draft");
  const [edit, setEdit] = useState<Pick>();
  return <>
    <PageTitle title="Draft" detail="Run the draw, reveal lottery slots, and enter selections." />
    <QueryView query={query}>{(draft) => <>
      <Lottery draft={draft} /><DraftTools draft={draft} /><ProspectPicker draft={draft} />
      {edit && <PickResolution key={edit.id} pick={edit} close={() => {
        document.getElementById(`edit-pick-${edit.id}`)?.focus();
        setEdit(undefined);
      }} />}
      <DraftBoard draft={draft} selected={edit?.id} onSelect={(pick) => {
        setEdit(pick);
        requestAnimationFrame(() => {
          const editor = document.querySelector(".draft-edit-anchor");
          editor?.scrollIntoView({ block: "center" });
          editor?.querySelector("select")?.focus({ preventScroll: true });
        });
      }} />
    </>}</QueryView>
  </>;
}
