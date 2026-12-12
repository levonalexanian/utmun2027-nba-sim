import type { Draft, Pick } from "../api/types";
import { Empty, Panel, TeamChip } from "../ui/ui";
import { PlayerLink } from "./components";
import { pickStatus } from "./pick-description";
import "./draft-board.css";

type NumberedPick = Pick & { pickNumber: number };

export function numberedPicks(picks: Pick[]) {
  return picks
    .filter((pick): pick is NumberedPick => pick.pickNumber !== null)
    .sort((a, b) => a.pickNumber - b.pickNumber);
}

export function visibleLotterySlots(lottery: Draft["lottery"]) {
  return [...lottery.slots]
    .sort((a, b) => b.pickNumber - a.pickNumber)
    .slice(0, lottery.revealedCount);
}

export function pickOnClock(draft: Draft) {
  return draft.picks.find(
    (pick): pick is NumberedPick =>
      pick.id === draft.onTheClock && pick.pickNumber !== null,
  );
}

function PickLabel({ pick }: { pick: Pick }) {
  return (
    <>
      {pick.playerSlug ? (
        <PlayerLink
          className="min-h-11 inline-flex items-center hover:underline"
          slug={pick.playerSlug}
          name={pick.playerName}
        />
      ) : (
        <span className="text-muted">
          {pick.status === "AVAILABLE"
            ? "Awaiting selection"
            : pickStatus(pick)}
        </span>
      )}
    </>
  );
}

export function PickOrigin({
  pick,
  round,
}: {
  pick: Pick;
  round: NumberedPick[];
}) {
  const legacy = round.filter(
    (item) => !["LVJ", "SEA"].includes(item.originalTeam),
  );
  const index = legacy.findIndex((item) => item.id === pick.id);
  const ranked = pick.year >= 2027 && round.length === 32 && index >= 0;
  const placement =
    pick.year === 2027 &&
    pick.round === 1 &&
    ["WAS", "UTA"].includes(pick.originalTeam);
  return (
    <span className="text-xs text-muted">
      Via {pick.originalTeam}
      {ranked && ` · Legacy #${String(index + (pick.round === 1 ? 1 : 31))}`}
      {placement && " · Placement uses committee slot"}
      {pick.status === "UNRESOLVED" && pick.ownerTeam && " · Provisional owner"}
    </span>
  );
}

export function DraftBoard({
  draft,
  selected,
}: {
  draft: Draft;
  selected?: number | undefined;
}) {
  const visible = numberedPicks(draft.picks);
  return (
    <>
      {[1, 2].map((round) => {
        const picks = visible.filter((pick) => pick.round === round);
        return (
          <Panel title={`Round ${String(round)}`} key={round}>
            {picks.length ? (
              <ol className="draft-grid">
                {picks.map((pick) => {
                  const current = pick.id === draft.onTheClock;
                  return (
                    <li
                      className={`draft-cell ${current || selected === pick.id ? "draft-current" : ""}`}
                      key={pick.id}
                    >
                      <span className="cluster justify-between">
                        <span className="eyebrow">#{pick.pickNumber}</span>
                        <TeamChip abbr={pick.ownerTeam} size={20} />
                      </span>
                      <PickOrigin pick={pick} round={picks} />
                      <PickLabel pick={pick} />
                      {current && (
                        <span className="badge current">On the clock</span>
                      )}
                      {pick.resolutionNotes && (
                        <span className="text-xs text-muted">
                          {pick.resolutionNotes}
                        </span>
                      )}
                      {pick.protectionNotes && (
                        <span className="text-xs text-muted">
                          {pick.protectionNotes}
                        </span>
                      )}
                    </li>
                  );
                })}
              </ol>
            ) : (
              <Empty>
                Round order appears when the League Office releases it.
              </Empty>
            )}
          </Panel>
        );
      })}
    </>
  );
}

export function LotterySlots({ lottery }: { lottery: Draft["lottery"] }) {
  const visible = visibleLotterySlots(lottery);
  return visible.length ? (
    <ol className="lottery-slots panel-pad">
      {visible.map((slot) => (
        <li key={slot.pickNumber} className="cluster">
          <strong className="score">#{slot.pickNumber}</strong>
          <TeamChip abbr={slot.team} />
        </li>
      ))}
    </ol>
  ) : (
    <Empty>
      {lottery.ran
        ? "Lottery results are awaiting the first reveal."
        : "Lottery results appear when the League Office runs the draw."}
    </Empty>
  );
}
