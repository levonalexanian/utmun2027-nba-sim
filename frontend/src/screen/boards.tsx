import { useEffect, useState, type CSSProperties } from "react";
import { api } from "../api/client";
import type { Draft } from "../api/types";
import { useQuery } from "../api/use-query";
import { CutoffLegend, GamesBack, ScoreRows, Streak, cutoffClass, releasedResults, scorePresentation } from "../public/components";
import { conferenceLabel, useLatestResults, useTeamNames } from "../public/data";
import { numberedPicks, pickOnClock, visibleLotterySlots } from "../public/draft-board";
import { groupPlayIn } from "../public/play-in";
import { Bracket } from "../public/playoffs";
import { PopularityChart, PopularityMeter } from "../public/popularity";
import { fraction, missing } from "../ui/format";
import { projectorPoll } from "../ui/polling";
import { QueryView } from "../ui/query-view";
import { Empty, TeamChip } from "../ui/ui";
import { ScreenTitle } from "./title";

const revealDwellMs = 300;

type LotterySlot = Draft["lottery"]["slots"][number];

function useLotteryReveal(year: number, slots: LotterySlot[]) {
  const [reveal, setReveal] = useState({ year, slots, queue: [] as LotterySlot[] });
  const sameSlot = (left: LotterySlot, right?: LotterySlot) => left.pickNumber === right?.pickNumber && left.team === right.team;
  if (year !== reveal.year || slots.length !== reveal.slots.length ||
      reveal.slots.some((slot, index) => !sameSlot(slot, slots[index]))) {
    const continued = year === reveal.year && reveal.slots.every((slot, index) => sameSlot(slot, slots[index]));
    setReveal({ year, slots, queue: continued ? [...reveal.queue, ...slots.slice(reveal.slots.length)] : [] });
  }
  const current = reveal.queue[0];
  useEffect(() => {
    if (!current) return;
    const timer = window.setTimeout(() => setReveal((previous) => ({ ...previous, queue: previous.queue.slice(1) })), revealDwellMs);
    return () => window.clearTimeout(timer);
  }, [current]);
  return current;
}

export function ScreenDraft() {
  const query = useQuery("/api/draft", api.draft, projectorPoll);
  return <>
    <ScreenTitle title="Draft night" detail={query.data ? `${query.data.year} draft` : undefined} />
    <QueryView query={query}>{(draft) => <DraftDisplay draft={draft} />}</QueryView>
  </>;
}

function DraftDisplay({ draft }: { draft: Draft }) {
  const clock = pickOnClock(draft);
  const ordered = numberedPicks(draft.picks);
  const last = ordered.filter(({ playerSlug }) => playerSlug).at(-1);
  const next = ordered.filter((pick) => clock && pick.pickNumber > clock.pickNumber && !pick.playerSlug && pick.status !== "FORFEITED").slice(0, 3);
  const lottery = visibleLotterySlots(draft.lottery);
  const queued = useLotteryReveal(draft.year, lottery);
  const latest = queued ?? (!clock && !last ? lottery.at(-1) : undefined);
  const finished = ordered.length > 0 && ordered.every((pick) => pick.status === "USED" || pick.status === "FORFEITED");
  return <div className="screen-draft">
    <section className="panel screen-clock">
      {latest && (queued || !finished) ? <div className="screen-reveal" key={latest.pickNumber}>
        <p className="eyebrow text-accent">Lottery reveal · No. {latest.pickNumber}</p><TeamChip abbr={latest.team} size={160} />
      </div> : clock?.status === "UNRESOLVED" ? <>
        <p className="eyebrow text-accent">Awaiting protection ruling</p>
        <TeamChip abbr={clock.originalTeam} size={160} />
        <p className="display text-[64px]">Pick {clock.pickNumber} · Round {clock.round}</p>
      </> : clock ? <>
        <p className="eyebrow text-accent">On the clock</p><TeamChip abbr={clock.ownerTeam} size={160} />
        <p className="display text-[64px]">Pick {clock.pickNumber} · Round {clock.round}</p>
      </> : finished || last ? <>
        <p className="eyebrow">Draft board</p>
        <h2 className="text-[76px]">{finished ? "Draft complete" : "Awaiting the next pick"}</h2>
      </> : <>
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
}

export function ScreenResults() {
  const query = useLatestResults(projectorPoll);
  return <>
    <ScreenTitle title="Final scores" detail={query.data?.day != null ? `Day ${query.data.day}` : undefined} />
    <QueryView query={query}>{({ games }) => {
      const finals = releasedResults(games).slice(0, 32);
      const rows = Math.ceil(finals.length / 4);
      return finals.length ? <div className="screen-results" style={{
        "--result-rows": rows, "--result-score": rows > 3 ? "54px" : rows === 3 ? "72px" : "96px",
        "--result-chip": rows > 3 ? "40px" : "54px",
      } as CSSProperties}>{finals.map((game) => <article key={game.id} className="panel" aria-label={scorePresentation(game).label}>
        <p className="eyebrow">{scorePresentation(game).status}</p>
        <ScoreRows game={game} />
      </article>)}</div> : <div className="panel"><Empty>Scores appear as the League Office releases the results.</Empty></div>;
    }}</QueryView>
  </>;
}

export function ScreenPopularity() {
  const query = useQuery("/api/popularity", api.popularity, projectorPoll);
  return <>
    <ScreenTitle title="League popularity" detail="Current reading" />
    <QueryView query={query}>{(data) => <div className="screen-popularity">
      <section className="panel panel-pad"><PopularityMeter data={data} /></section>
      <section className="panel panel-pad"><h2 className="text-[42px]">History</h2><PopularityChart data={data} /></section>
    </div>}</QueryView>
  </>;
}

export function ScreenStandings() {
  const query = useQuery("/api/standings", api.standings, projectorPoll);
  const { names } = useTeamNames();
  return <>
    <ScreenTitle title="League standings" detail="Regular season" />
    <QueryView query={query} rows={12}>{({ conferences }) => <div className="screen-standings">
      {conferences.map(({ conference, teams }) => <section key={conference} className="panel">
        <h2>{conferenceLabel(conference)}</h2>
        <table className="screen-table">
          <caption className="sr-only">{conferenceLabel(conference)} standings</caption>
          <thead><tr>{["Seed", "Team", "W", "L", "Pct", "GB", "Strk"].map((heading) => <th key={heading} scope="col">{heading}</th>)}</tr></thead>
          <tbody>{teams.map((row) => <tr key={row.team} className={cutoffClass(row)}>
            <td>{row.seed}</td><th scope="row"><TeamChip abbr={row.team} /><span>{names[row.team] ?? row.team}</span></th>
            <td>{row.wins}</td><td>{row.losses}</td><td>{fraction(row.winPct)}</td>
            <td><GamesBack value={row.gamesBack} /></td><td><Streak value={row.streak} /></td>
          </tr>)}</tbody>
        </table>
        <CutoffLegend />
      </section>)}
    </div>}</QueryView>
  </>;
}

export function ScreenBracket() {
  const query = useQuery("/api/playoffs", api.playoffs, projectorPoll);
  return <>
    <ScreenTitle title="Playoff bracket" detail="Best of seven" />
    <QueryView query={query}>{({ series, playIn }) => <>
      {!!playIn.length && <div className="screen-playin">
        <h2>Play-in</h2>
        {Object.values(groupPlayIn(playIn)).flat().map(({ game, label }) => {
          const score = scorePresentation(game);
          return <div className="panel" key={game.id} role="group" aria-label={`${label}. ${score.label}`}>
            <span className="eyebrow">{label}</span>
            <TeamChip abbr={game.awayTeam} />{score.final ? game.awayScore : missing}
            <TeamChip abbr={game.homeTeam} />{score.final ? game.homeScore : missing}
          </div>;
        })}
      </div>}
      <Bracket series={series} projector />
    </>}</QueryView>
  </>;
}
