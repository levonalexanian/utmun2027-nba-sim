import type { Pick as DraftPick } from "../api/types";

export type PickTerms = Pick<
  DraftPick,
  | "year"
  | "round"
  | "originalTeam"
  | "pickNumber"
  | "protectionNotes"
  | "resolutionNotes"
>;

export function pickStatus(pick: DraftPick) {
  if (pick.status === "FORFEITED")
    return pick.ownerTeam ? "Passed" : "Forfeited";
  if (pick.status === "UNRESOLVED") return "Awaiting protection ruling";
  return pick.status === "USED" ? "Used" : "Available";
}

type PickDescriptionProps =
  | { pick: PickTerms; showStatus?: false }
  | { pick: DraftPick; showStatus: true };

export function PickDescription({ pick, showStatus }: PickDescriptionProps) {
  return (
    <div className="free-text">
      <strong>
        {pick.year} · Round {pick.round}
      </strong>{" "}
      <span className="text-muted">
        via {pick.originalTeam}
        {pick.pickNumber ? ` · Pick ${String(pick.pickNumber)}` : ""}
      </span>
      {showStatus && (
        <p>
          {pickStatus(pick)}
          {pick.playerName && ` · ${pick.playerName}`}
        </p>
      )}
      {pick.protectionNotes && (
        <p className="text-muted">{pick.protectionNotes}</p>
      )}
      {pick.resolutionNotes && (
        <p className="text-muted">{pick.resolutionNotes}</p>
      )}
    </div>
  );
}
