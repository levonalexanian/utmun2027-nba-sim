import type { CSSProperties } from "react";
import { api } from "../api/client";
import { apiUrl } from "../api/transport";
import { useQuery } from "../api/use-query";
import { ScoreRows } from "../public/components";
import { pickOnClock } from "../public/draft";
import { PopularityChart, PopularityMeter } from "../public/league";
import { QueryView } from "../ui/query-view";
import { Empty, TeamChip } from "../ui/ui";
import { ScreenTitle } from "./screen";

export function ScreenDraft() {
  const query = useQuery("/api/draft", api.draft, 5000);
  return <>
    <ScreenTitle title="Draft night" detail={query.data ? `${query.data.year} draft` : undefined} />
    <QueryView query={query}>{(draft) => {
      const clock = pickOnClock(draft);
      const ordered = [...draft.picks].filter((pick) => pick.pickNumber !== null).sort((a, b) => a.pickNumber! - b.pickNumber!);
      const last = ordered.filter(({ playerSlug }) => playerSlug).at(-1);
      const next = ordered.filter((pick) => clock && pick.pickNumber! > clock.pickNumber! && !pick.playerSlug && pick.status !== "FORFEITED").slice(0, 3);
      const lottery = [...draft.lottery.slots].sort((a, b) => b.pickNumber - a.pickNumber).slice(0, draft.lottery.revealedCount);
      const latest = lottery.at(-1);
      const finished = last && draft.picks.every((pick) => pick.status === "USED" || pick.status === "FORFEITED");
      return <div className="screen-draft">
        <section className="panel screen-clock">
          {clock ? <>
            <p className="eyebrow text-accent">On the clock</p><TeamChip abbr={clock.ownerTeam} size={160} />
            <p className="display text-[64px]">Pick {clock.pickNumber} · Round {clock.round}</p>
          </> : last ? <>
            <p className="eyebrow">Draft board</p>
            <h2 className="text-[76px]">{finished ? "Draft complete" : "Awaiting the next pick"}</h2>
          </> : latest ? <div className="screen-reveal" key={latest.pickNumber}>
            <p className="eyebrow text-accent">Lottery reveal · No. {latest.pickNumber}</p><TeamChip abbr={latest.team} size={160} />
          </div> : <>
            <p className="eyebrow">Draft board</p>
            <h2 className="text-[76px]">{draft.lottery.ran ? "Awaiting reveal" : "Awaiting the first pick"}</h2>
            <p className="text-muted">The League Office will announce the order.</p>
          </>}
        </section>
        <div className="screen-draft-side">
          <section className="panel panel-pad"><h2>Last selection</h2>
            {last?.playerSlug ? <div className="cluster"><TeamChip abbr={last.ownerTeam} size={40} /><strong>{last.playerName ?? "Player selected"}</strong></div> : <p className="text-muted">No selections announced.</p>}
          </section>
          <section className="panel panel-pad"><h2>Next three</h2>
            {next.length ? <ol>{next.map((pick) => <li className="cluster" key={pick.id}><span className="text-muted">#{pick.pickNumber}</span><TeamChip abbr={pick.ownerTeam} size={40} /></li>)}</ol> :
              <p className="text-muted">Upcoming selections appear once the order is released.</p>}
          </section>
          {lottery.length > 0 && <section className="panel panel-pad"><h2>Lottery revealed · {draft.lottery.revealedCount}/{draft.lottery.total}</h2>
            <div className="cluster">{lottery.slice(-8).map(({ pickNumber, team }) => <span className="cluster" key={pickNumber}>#{pickNumber} <TeamChip abbr={team} /></span>)}</div>
          </section>}
        </div>
      </div>;
    }}</QueryView>
  </>;
}

export function ScreenResults() {
  const filters = { limit: 32 };
  const query = useQuery(apiUrl("/schedule", filters), (signal) => api.schedule(filters, signal), 5000);
  return <>
    <ScreenTitle title="Final scores" detail={query.data?.day != null ? `Day ${query.data.day}` : undefined} />
    <QueryView query={query}>{({ games }) => {
      const finals = games.filter((game) => game.status === "FINAL" && game.revealed);
      const rows = Math.ceil(finals.length / 4);
      return finals.length ? <div className="screen-results" style={{
        "--result-rows": rows, "--result-score": rows > 3 ? "54px" : rows === 3 ? "72px" : "96px",
        "--result-chip": rows > 3 ? "40px" : "54px",
      } as CSSProperties}>{finals.map((game) => <article key={game.id} className="panel">
        <p className="eyebrow">{game.overtimePeriods ? "Final · OT" : "Final"}</p>
        <ScoreRows game={game} large />
      </article>)}</div> : <div className="panel"><Empty>Scores appear as the League Office releases the results.</Empty></div>;
    }}</QueryView>
  </>;
}

export function ScreenPopularity() {
  const query = useQuery("/api/popularity", api.popularity, 5000);
  return <>
    <ScreenTitle title="League popularity" detail="Current reading" />
    <QueryView query={query}>{(data) => <div className="screen-popularity">
      <section className="panel panel-pad"><PopularityMeter data={data} /></section>
      <section className="panel panel-pad"><h2 className="text-[42px]">History</h2><PopularityChart data={data} /></section>
    </div>}</QueryView>
  </>;
}
