import type { Draft, Pick } from "../api/types";
import { Empty, Panel, TeamChip } from "../ui/ui";
import { PlayerLink } from "./components";
import "./draft-board.css";

type NumberedPick = Pick & { pickNumber: number };

export function numberedPicks(picks: Pick[]) {
  return picks.filter((pick): pick is NumberedPick => pick.pickNumber !== null).sort((a, b) => a.pickNumber - b.pickNumber);
}

export function visibleLotterySlots(lottery: Draft["lottery"]) {
  return [...lottery.slots].sort((a, b) => b.pickNumber - a.pickNumber).slice(0, lottery.revealedCount);
}

export function pickOnClock(draft: Draft) {
  return numberedPicks(draft.picks).find((pick) => pick.id === draft.onTheClock);
}

function PickLabel({ pick }: { pick: Pick }) {
  return <>{pick.playerSlug ? <PlayerLink className="min-h-11 inline-flex items-center hover:underline" slug={pick.playerSlug} name={pick.playerName} /> :
    <span className="text-muted">{pick.status === "FORFEITED" ? "Forfeited" : pick.status === "UNRESOLVED" ? "Awaiting protection ruling" : "Awaiting selection"}</span>}</>;
}

export function DraftBoard({ draft, onSelect, selected }: { draft: Draft; onSelect?: (pick: Pick) => void; selected?: number }) {
  const clock = pickOnClock(draft);
  const visible = numberedPicks(draft.picks);
  return <>
    {[1, 2].map((round) => {
      const picks = visible.filter((pick) => pick.round === round);
      return <Panel title={`Round ${round}`} key={round}>
        {picks.length ? <ol className="draft-grid">{picks.map((pick) => {
          const current = pick.id === clock?.id;
          const editable = Boolean(onSelect && !pick.playerSlug && (pick.status === "UNRESOLVED" || (current && pick.status === "AVAILABLE")));
          const contents = <>
            <span className="cluster justify-between">
              <span className="eyebrow">#{pick.pickNumber}</span><TeamChip abbr={pick.ownerTeam} size={20} />
            </span>
            <PickLabel pick={pick} />
            {current && <span className="badge current">On the clock</span>}
            {pick.resolutionNotes && <span className="text-xs text-muted">{pick.resolutionNotes}</span>}
            {pick.protectionNotes && <span className="text-xs text-muted">{pick.protectionNotes}</span>}
          </>;
          return <li className={`draft-cell ${current || selected === pick.id ? "draft-current" : ""} ${editable ? "draft-cell-editable" : ""}`} key={pick.id}>
            {editable ? <button className="draft-edit-button" type="button" id={`edit-pick-${pick.id}`}
              aria-label={`Edit pick ${pick.pickNumber}, ${pick.ownerTeam ?? "team undecided"}`} onClick={() => onSelect?.(pick)}>
              {contents}
            </button> : contents}
          </li>;
        })}</ol> : <Empty>Round order appears when the League Office releases it.</Empty>}
      </Panel>;
    })}
  </>;
}

export function LotterySlots({ lottery }: { lottery: Draft["lottery"] }) {
  const visible = visibleLotterySlots(lottery);
  return visible.length ? <ol className="lottery-slots panel-pad">
    {visible.map((slot) => <li key={slot.pickNumber} className="cluster"><strong className="score">#{slot.pickNumber}</strong><TeamChip abbr={slot.team} /></li>)}
  </ol> : <Empty>{lottery.ran ? "Lottery results are awaiting the first reveal." : "Lottery results appear when the League Office runs the draw."}</Empty>;
}
