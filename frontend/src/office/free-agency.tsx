import { useState } from "react";
import type { OfficeFreeAgent } from "../api/types";
import { useTeams } from "../public/competition";
import { TeamSelect } from "../public/components";
import { QueryView } from "../ui/query-view";
import { DataTable, Empty, ErrorPanel, PageTitle, Panel, TeamChip } from "../ui/ui";
import { words, missing } from "../ui/format";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";
import { TeamLink } from "../public/components";

function AgentBids({ entry, names }: { entry: OfficeFreeAgent; names: Record<string, string> }) {
  const action = useOfficeAction("free-agency", "teams", "contracts", "trade-validation");
  const [team, setTeam] = useState("");
  const [cost, setCost] = useState("");
  const [notes, setNotes] = useState("");
  const [reason, setReason] = useState("");
  const available = entry.status === "AVAILABLE";
  const highest = entry.bids.filter((bid) => bid.valid && bid.status === "PENDING").reduce((max, bid) => Math.max(max, bid.salaryCost), 0);
  return <Panel title={entry.player.name} actions={<span className="badge">{words(entry.status)}</span>}>
    <div className="panel-pad stack">
      <div className="cluster"><span className="eyebrow">Allowed teams</span>{entry.allowedTeams.length ? entry.allowedTeams.map((team) => <TeamLink key={team} abbr={team} />) : <span>Unrestricted</span>}</div>
      {entry.signedTeam && <div className="cluster"><TeamChip abbr={entry.signedTeam} /><span>Signed at {entry.salaryCost} cost</span></div>}
      {action.error && <ErrorPanel error={action.error} />}
      {entry.bids.length ? <div className="panel"><DataTable caption={`${entry.player.name} free-agent bids`} rows={entry.bids} rowKey={(bid) => bid.id} columns={[
        { id: "team", label: "Team", pinned: true, cell: ({ team }) => <TeamChip abbr={team} size={20} /> },
        { id: "attempt", label: "Bid", numeric: true, cell: (bid) => bid.attempt },
        { id: "salary", label: "Salary", numeric: true, cell: (bid) => bid.salaryCost },
        { id: "room", label: "Cap room after", numeric: true, cell: (bid) => bid.capRoomAfter ?? missing },
        { id: "status", label: "Status", cell: (bid) => bid.status !== "PENDING" ? words(bid.status) :
          !bid.valid ? <span className="text-loss">× Invalid now</span> : bid.salaryCost === highest ? <span className="badge">Highest valid</span> : "✓ Valid" },
        { id: "action", label: "Decision", cell: (bid) => available && bid.status === "PENDING" ? <button type="button" className="action"
          disabled={!bid.valid || action.busy} onClick={() => void action.run(() => action.api.award(entry.id, bid.id, reason.trim()), "Player signed.", {
            title: `Award ${entry.player.name} to ${bid.team}?`, detail: `Salary cost ${bid.salaryCost}. Remaining bids are closed.`, label: "Award bid",
          })}>Award</button> : missing },
      ]} /></div> : <p className="text-muted">No bids recorded.</p>}
      {available && <>
        <form className="flex flex-wrap items-end gap-3" onSubmit={async (event) => {
          event.preventDefault();
          if (await action.run(() => action.api.bid(entry.id, { team, salaryCost: Number(cost), notes: notes.trim() }), "Free-agent bid recorded.")) {
            setCost("");
            setNotes("");
          }
        }}>
          <TeamSelect names={names} value={team} onChange={setTeam} all="Choose a team" />
          <label className="form-label">Bid salary<input className="field w-28" type="number" min={1} required value={cost} onChange={(event) => setCost(event.target.value)} /></label>
          <label className="form-label flex-1 min-w-36">Bid note<input className="field" value={notes} onChange={(event) => setNotes(event.target.value)} /></label>
          <button className="action primary" disabled={action.busy || !team || !cost}>Record bid</button>
        </form>
        <div className="flex flex-wrap items-end gap-3 border-t border-line pt-3">
          <label className="form-label flex-1 min-w-36">Decision reason<input className="field" value={reason} onChange={(event) => setReason(event.target.value)} /></label>
          <button className="action danger" type="button" disabled={action.busy} onClick={() => void action.run(
            () => action.api.closeFreeAgent(entry.id, reason.trim()), "Listing closed.", { title: "Close this listing without signing?", label: "Close listing", danger: true },
          )}>Close without signing</button>
        </div>
      </>}
    </div>
  </Panel>;
}

export function FreeAgencyPage() {
  const { api } = useOffice();
  const query = useOfficeQuery("office-agents", api.freeAgents, 0, "free-agency");
  const { names } = useTeams();
  const action = useOfficeAction("free-agency", "teams", "contracts", "trade-validation");
  const [slug, setSlug] = useState("");
  const [allowed, setAllowed] = useState<string[]>([]);
  const [notes, setNotes] = useState("");
  const [search, setSearch] = useState("");
  return <>
    <PageTitle title="Free agency" detail="Record up to two bids per team and award signings." />
    <Panel title="Announce a free agent">
      <form className="panel-pad stack" onSubmit={async (event) => {
        event.preventDefault();
        if (await action.run(() => action.api.listFreeAgent({ playerSlug: slug.trim(), allowedTeams: allowed, notes: notes.trim() }),
          "Free agent announced.", { title: "Publish this free-agent listing?", label: "Publish listing" })) {
          setSlug(""); setAllowed([]); setNotes("");
        }
      }}>
        {action.error && <ErrorPanel error={action.error} />}
        <div className="office-form-grid">
          <label className="form-label">Player slug<input className="field" required value={slug} onChange={(event) => setSlug(event.target.value)} /></label>
          <label className="form-label">Listing note<input className="field" value={notes} onChange={(event) => setNotes(event.target.value)} /></label>
        </div>
        <TeamSelect names={names} value="" label="Add an eligible team" onChange={(team) => {
          if (team && !allowed.includes(team)) setAllowed([...allowed, team]);
        }} all="Unrestricted unless teams are added" />
        {!!allowed.length && <div className="cluster">{allowed.map((team) => <button key={team} type="button" className="action" onClick={() => setAllowed(allowed.filter((item) => item !== team))}>Remove {team}</button>)}</div>}
        <button className="action justify-self-start" disabled={action.busy || !slug.trim()}>Publish listing</button>
      </form>
    </Panel>
    <label className="form-label">Find a free agent<input type="search" className="field" data-office-search value={search} onChange={(event) => setSearch(event.target.value)} /></label>
    <QueryView query={query}>{({ freeAgents }) => {
      const filtered = freeAgents.filter(({ player }) => player.name.toLowerCase().includes(search.toLowerCase()));
      return filtered.length ? filtered.map((entry) => <AgentBids key={entry.id} entry={entry} names={names} />) :
        <Panel><Empty>{search ? "No free agents match this search." : "Players appear after the League Office opens a listing."}</Empty></Panel>;
    }}</QueryView>
  </>;
}
