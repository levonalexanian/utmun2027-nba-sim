import { useId, useState } from "react";
import type { Playoffs, Series } from "../api/types";
import { api } from "../api/client";
import { useQuery } from "../api/use-query";
import { missing, seasonLabel } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { Empty, PageTitle, Panel, Tabs, TeamChip } from "../ui/ui";
import { ScoreGrid, publicPoll } from "./components";
import { useTeams } from "./competition";

const rounds = [
  ["FIRST_ROUND", "First round"], ["CONFERENCE_SEMIFINALS", "Semifinals"],
  ["CONFERENCE_FINALS", "Conference finals"], ["FINALS", "Finals"],
] as const;

function SeriesCard({ series }: { series: Series }) {
  const teams = [
    [series.higherSeedTeam, series.higherSeed, series.higherSeedWins],
    [series.lowerSeedTeam, series.lowerSeed, series.lowerSeedWins],
  ] as const;
  return <article className={`series-card panel ${series.winnerTeam ? "series-complete" : ""}`} aria-label={`${series.higherSeedTeam} versus ${series.lowerSeedTeam}`}>
    {teams.map(([team, seed, wins]) => <div key={team} className="series-team">
      <span className="text-muted">{seed ?? missing}</span><TeamChip abbr={team} size={20} />
      <span>{series.winnerTeam === team && <span aria-label="Series winner">✓</span>}</span><strong className="score">{wins}</strong>
    </div>)}
  </article>;
}

export function Bracket({ series, projector = false }: { series: Series[]; projector?: boolean }) {
  const [round, setRound] = useState("FIRST_ROUND");
  const tabsId = useId();
  const visible = series.filter((item) => item.revealed);
  if (!visible.length) return <div className="panel"><Empty>Matchups appear when the League Office reveals the playoff round.</Empty></div>;
  const bySlot = (items: Series[]) => [...items].sort((a, b) => a.slot.localeCompare(b.slot, undefined, { numeric: true }));
  return <>
    {!projector && <div className="bracket-mobile grid gap-3">
      <Tabs id={tabsId} label="Playoff round" options={rounds} selected={round} select={setRound} className="cluster" />
      {rounds.map(([key]) => {
        const matchups = bySlot(visible.filter((item) => item.round === key));
        return <div key={key} role="tabpanel" id={`${tabsId}-panel-${key}`} aria-labelledby={`${tabsId}-tab-${key}`}
          tabIndex={0} hidden={key !== round}>
          <div className="grid gap-3">{matchups.length ? matchups.map((series) => <SeriesCard key={series.id} series={series} />) :
            <div className="panel"><Empty>This round is awaiting its matchups.</Empty></div>}</div>
        </div>;
      })}
    </div>}
    <div className={`bracket-desktop ${projector ? "bracket-projection" : ""}`}>
      <div className="bracket-side">
        <h3>Eastern Conference</h3>
        <div className="bracket-side-rounds">{rounds.slice(0, 3).map(([key, label]) => <div className="bracket-round" key={key}>
          <p className="eyebrow">{label}</p>
          <div>{bySlot(visible.filter((series) => series.conference === "EAST" && series.round === key)).map((series) => <SeriesCard key={series.id} series={series} />)}</div>
        </div>)}</div>
      </div>
      <div className="bracket-final">
        <p className="eyebrow">The Finals</p>
        {visible.filter(({ round }) => round === "FINALS").map((series) => <SeriesCard key={series.id} series={series} />)}
      </div>
      <div className="bracket-side">
        <h3>Western Conference</h3>
        <div className="bracket-side-rounds">{[...rounds.slice(0, 3)].reverse().map(([key, label]) => <div className="bracket-round" key={key}>
          <p className="eyebrow">{label}</p>
          <div>{bySlot(visible.filter((series) => series.conference === "WEST" && series.round === key)).map((series) => <SeriesCard key={series.id} series={series} />)}</div>
        </div>)}</div>
      </div>
    </div>
  </>;
}

function PlayIn({ games }: { games: Playoffs["playIn"] }) {
  const teams = useTeams();
  const conferences = Object.fromEntries(teams.data?.map((team) => [team.abbreviation, team.conference]) ?? []);
  if (!games.length) return <Empty>The play-in field is set after the regular season.</Empty>;
  if (!teams.data) return <div className="panel-pad"><ScoreGrid games={games} /></div>;
  return <div className="league-columns panel-pad">
    {[["EAST", "East"], ["WEST", "West"]].map(([key, label]) => <section className="grid gap-2" key={key}>
      <h3 className="text-lg">{label} play-in</h3>
      <ScoreGrid games={games.filter((game) => conferences[game.homeTeam] === key)} empty="Matchups will appear once announced." />
    </section>)}
  </div>;
}

export function PlayoffsPage() {
  const query = useQuery("/api/playoffs", api.playoffs, publicPoll);
  return <>
    <PageTitle title="Playoffs" detail={query.data ? `${seasonLabel(query.data.seasonYear)} · Play-in tournament and championship bracket` : undefined} />
    <QueryView query={query}>{({ playIn, series }) => <>
      <Panel title="Play-in tournament"><PlayIn games={playIn} /></Panel>
      <Bracket series={series} />
    </>}</QueryView>
  </>;
}
