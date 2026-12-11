import { Link } from "react-router";
import { api } from "../api/client";
import type { Draft, Pick } from "../api/types";
import { useQuery } from "../api/use-query";
import { missing, words } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { Empty, PageTitle, Panel, TeamChip } from "../ui/ui";
import { RowList, publicPoll } from "./components";

export function pickOnClock(draft: Draft) {
  return draft.picks.find((pick) => pick.id === draft.onTheClock && pick.pickNumber !== null);
}

export function playerLabel(slug: string) {
  return words(slug.replaceAll("-", "_")).replace(/\b[a-z]/g, (letter) => letter.toUpperCase());
}

export function PickLabel({ pick }: { pick: Pick }) {
  return <>{pick.playerSlug ? <Link className="min-h-11 inline-flex items-center hover:underline" to={`/players/${pick.playerSlug}`}>{playerLabel(pick.playerSlug)}</Link> :
    <span className="text-muted">{pick.status === "FORFEITED" ? "Forfeited" : "Awaiting selection"}</span>}</>;
}

export function DraftBoard({ draft, onSelect, selected }: { draft: Draft; onSelect?: (pick: Pick) => void; selected?: number }) {
  const clock = pickOnClock(draft);
  const visible = draft.picks.filter((pick) => pick.pickNumber !== null);
  return <>
    {[1, 2].map((round) => {
      const picks = visible.filter((pick) => pick.round === round).sort((a, b) => a.pickNumber! - b.pickNumber!);
      return <Panel title={`Round ${round}`} key={round}>
        {picks.length ? <ol className="draft-grid">{picks.map((pick) => {
          const current = pick.id === clock?.id;
          return <li className={`draft-cell ${current || selected === pick.id ? "draft-current" : ""}`} key={pick.id}>
            <div className="cluster justify-between">
              <span className="eyebrow">#{pick.pickNumber}</span><TeamChip abbr={pick.ownerTeam} size={20} />
            </div>
            <PickLabel pick={pick} />
            {current && <span className="badge current">On the clock</span>}
            {pick.protectionNotes && <p className="text-xs text-muted">{pick.protectionNotes}</p>}
            {onSelect && pick.status !== "USED" && <button type="button" className="action w-full" onClick={() => onSelect(pick)}>Edit pick</button>}
          </li>;
        })}</ol> : <Empty>Round order appears when the League Office releases it.</Empty>}
      </Panel>;
    })}
  </>;
}

export function LotterySlots({ lottery }: { lottery: Draft["lottery"] }) {
  const visible = [...lottery.slots].sort((a, b) => b.pickNumber - a.pickNumber).slice(0, lottery.revealedCount);
  return visible.length ? <ol className="lottery-slots panel-pad">
    {visible.map((slot) => <li key={slot.pickNumber} className="cluster"><strong className="score">#{slot.pickNumber}</strong><TeamChip abbr={slot.team} /></li>)}
  </ol> : <Empty>{lottery.ran ? "Lottery results are awaiting the first reveal." : "Lottery results appear when the League Office runs the draw."}</Empty>;
}

export function DraftPage() {
  const query = useQuery("draft", api.draft, publicPoll, 250);
  const clock = query.data && pickOnClock(query.data);
  return <>
    <PageTitle title="Draft" detail={query.data ? `${query.data.year} draft class` : undefined}
      actions={clock && <span className="badge current">On the clock · {clock.ownerTeam ?? missing}</span>} />
    <QueryView query={query}>{(draft) => <>
      <Panel title="Lottery results" actions={<span className="eyebrow">{draft.lottery.revealedCount}/{draft.lottery.total} revealed</span>}><LotterySlots lottery={draft.lottery} /></Panel>
      <DraftBoard draft={draft} />
      <Panel title="Remaining prospects">{draft.prospects.length ?
        <RowList>{draft.prospects.map((prospect) => <li key={prospect.id} className="cluster">
          <span className="eyebrow w-8">#{prospect.scoutingRank}</span>
          <Link to={`/players/${prospect.player.slug}`} className="inline-flex min-h-11 items-center hover:underline">{prospect.player.name}</Link>
          <span className="ml-auto badge">{prospect.player.position}</span>
        </li>)}</RowList> : <Empty>There are no remaining prospects in this draft class.</Empty>}</Panel>
    </>}</QueryView>
  </>;
}
