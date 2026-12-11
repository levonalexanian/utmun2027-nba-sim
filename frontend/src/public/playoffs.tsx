import { useId, useState, type CSSProperties } from "react";
import { api } from "../api/client";
import type { Conference, Game, Series } from "../api/types";
import { useQuery } from "../api/use-query";
import { missing, seasonLabel } from "../ui/format";
import { useDesktop } from "../ui/media";
import { publicPoll } from "../ui/polling";
import { QueryView } from "../ui/query-view";
import { Empty, PageTitle, Panel, Tabs, TeamChip } from "../ui/ui";
import { ScoreTile } from "./components";
import { conferenceLabel } from "./data";
import { groupPlayIn } from "./play-in";
import "./playoffs.css";

const rounds = [
  ["FIRST_ROUND", "First round"], ["CONFERENCE_SEMIFINALS", "Semifinals"],
  ["CONFERENCE_FINALS", "Conference finals"], ["FINALS", "Finals"],
] as const;

const paths = [
  { round: rounds[0], slots: ["1-8", "4-5", "2-7", "3-6"] },
  { round: rounds[1], slots: ["SF1", "SF2"] },
  { round: rounds[2], slots: ["CF"] },
];

function SeriesCard({ series }: { series: Series }) {
  const teams = [
    [series.higherSeedTeam, series.higherSeed, series.higherSeedWins],
    [series.lowerSeedTeam, series.lowerSeed, series.lowerSeedWins],
  ] as const;
  return <article className="panel series-card" aria-label={`${series.higherSeedTeam} versus ${series.lowerSeedTeam}`}>
    {teams.map(([team, seed, wins]) => <div key={team} className="series-team">
      <span className="text-muted">{seed ?? missing}</span><TeamChip abbr={team} size={20} />
      <span>{series.revealed && series.winnerTeam === team && <span role="img" aria-label="Series winner"><span aria-hidden="true">✓</span></span>}</span>
      <strong className="score">{wins}</strong>
    </div>)}
  </article>;
}

function BracketSide({ conference, prefix, bySlot }: {
  conference: Conference; prefix: "E" | "W"; bySlot: Map<string, Series>;
}) {
  return <section className="bracket-side" data-side={prefix}>
    <h3>{conferenceLabel(conference)}</h3>
    <div className="bracket-side-rounds">
      {paths.map(({ round: [key, title], slots }, column) => <div className="bracket-round" key={key}
        style={{ "--column": prefix === "E" ? column + 1 : paths.length - column } as CSSProperties}>
        <p className="eyebrow">{title}</p>
        <div className="bracket-slots" style={{ "--slots": slots.length } as CSSProperties}>
          {slots.map((slot) => {
            const series = bySlot.get(`${prefix}-${slot}`);
            return <div className="bracket-slot" key={slot} data-round={key}>{series && <SeriesCard series={series} />}</div>;
          })}
        </div>
      </div>)}
    </div>
  </section>;
}

export function Bracket({ series, projector = false }: { series: Series[]; projector?: boolean }) {
  const [round, setRound] = useState<string>(rounds[0][0]);
  const tabsId = useId();
  const desktop = useDesktop();
  if (!series.length) return <div className="panel"><Empty>Matchups appear when the League Office reveals the playoff round.</Empty></div>;
  const bySlot = new Map(series.map((matchup) => [matchup.slot, matchup]));
  if (!projector && !desktop) return <div className="grid gap-3">
    <Tabs id={tabsId} label="Playoff round" options={rounds} selected={round} select={setRound} className="cluster" />
    {rounds.map(([key]) => {
      const matchups = series.filter((item) => item.round === key);
      return <div key={key} role="tabpanel" id={`${tabsId}-panel-${key}`} aria-labelledby={`${tabsId}-tab-${key}`}
        tabIndex={0} hidden={key !== round}>
        <div className="grid gap-3">{matchups.length ? matchups.map((matchup) => <SeriesCard key={matchup.id} series={matchup} />) :
          <div className="panel"><Empty>This round is awaiting its matchups.</Empty></div>}</div>
      </div>;
    })}
  </div>;
  const finals = bySlot.get("FINALS");
  return <div className={`bracket-desktop ${projector ? "bracket-projection" : ""}`}>
    <BracketSide conference="EAST" prefix="E" bySlot={bySlot} />
    <div className="bracket-final">
      <p className="eyebrow">The Finals</p>
      <div className="bracket-final-slot">{finals && <SeriesCard series={finals} />}</div>
    </div>
    <BracketSide conference="WEST" prefix="W" bySlot={bySlot} />
  </div>;
}

function PlayIn({ games }: { games: Game[] }) {
  if (!games.length) return <Empty>The play-in field is set after the regular season.</Empty>;
  const byConference = groupPlayIn(games);
  return <div className="league-columns panel-pad">
    {(["EAST", "WEST"] as const).map((conference) => <section className="grid gap-2" key={conference}>
      <h3 className="text-lg">{conferenceLabel(conference)} play-in</h3>
      {byConference[conference].length ? <div className="score-grid">{byConference[conference].map(({ game, label }) =>
        <ScoreTile key={game.id} game={game} detail={label} />)}</div> : <Empty>Matchups will appear once announced.</Empty>}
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
