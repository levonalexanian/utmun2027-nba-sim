import type { Pick } from "../api/types";

export function PickDescription({ pick }: { pick: Pick }) {
  return <div className="free-text"><strong>{pick.year} · Round {pick.round}</strong> <span className="text-muted">via {pick.originalTeam}{pick.pickNumber ? ` · Pick ${pick.pickNumber}` : ""}</span>
    {pick.protectionNotes && <p className="text-muted">{pick.protectionNotes}</p>}
    {pick.resolutionNotes && <p className="text-muted">{pick.resolutionNotes}</p>}
  </div>;
}
