import { api } from "../api/client";
import { useQuery } from "../api/use-query";
import { missing } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { Empty, PageTitle, Panel } from "../ui/ui";
import { PlayerLink, RowList, publicPoll } from "./components";

import { DraftBoard, LotterySlots, pickOnClock } from "./draft-board";

export function DraftPage() {
  const query = useQuery("/api/draft", api.draft, publicPoll);
  const clock = query.data && pickOnClock(query.data);
  return (
    <>
      <PageTitle
        title="Draft"
        detail={
          query.data ? `${String(query.data.year)} draft class` : undefined
        }
        actions={
          clock && (
            <span className="badge current">
              {clock.status === "UNRESOLVED"
                ? `Protection ruling pending · ${clock.originalTeam}`
                : `On the clock · ${clock.ownerTeam ?? missing}`}
            </span>
          )
        }
      />
      <QueryView query={query}>
        {(draft) => (
          <>
            {draft.lottery.total > 0 && (
              <Panel
                title="Lottery results"
                actions={
                  <span className="eyebrow">
                    {draft.lottery.revealedCount}/{draft.lottery.total} revealed
                  </span>
                }
              >
                <LotterySlots lottery={draft.lottery} />
              </Panel>
            )}
            <DraftBoard draft={draft} />
            <Panel title="Remaining prospects">
              {draft.prospects.length ? (
                <RowList>
                  {draft.prospects.map((prospect) => (
                    <li key={prospect.id} className="cluster">
                      <span className="eyebrow w-8">
                        #{prospect.scoutingRank}
                      </span>
                      <PlayerLink
                        slug={prospect.player.slug}
                        name={prospect.player.name}
                        className="inline-flex min-h-11 items-center hover:underline"
                      />
                      <span className="ml-auto badge">
                        {prospect.player.position}
                      </span>
                    </li>
                  ))}
                </RowList>
              ) : (
                <Empty>
                  There are no remaining prospects in this draft class.
                </Empty>
              )}
            </Panel>
          </>
        )}
      </QueryView>
    </>
  );
}
