import type { Pick as DraftPick } from "../api/types";

export type PickTerms = Pick<DraftPick, "year" | "round" | "originalTeam" | "pickNumber" | "protectionNotes" | "resolutionNotes">;

export function PickDescription({ pick }: { pick: PickTerms }) {
  return <div className="free-text"><strong>{pick.year} · Round {pick.round}</strong> <span className="text-muted">via {pick.originalTeam}{pick.pickNumber ? ` · Pick ${pick.pickNumber}` : ""}</span>
    {pick.protectionNotes && <p className="text-muted">{pick.protectionNotes}</p>}
    {pick.resolutionNotes && <p className="text-muted">{pick.resolutionNotes}</p>}
  </div>;
}
