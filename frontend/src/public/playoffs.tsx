import { useEffect, useId, useRef, useState, type CSSProperties } from "react";
import { useSearchParams } from "react-router";
import { api } from "../api/client";
import type { Conference, Game, Series } from "../api/types";
import { useQuery } from "../api/use-query";
import { missing, seasonLabel } from "../ui/format";
import { useDesktop } from "../ui/media";
import { publicPoll } from "../ui/polling";
import { QueryView } from "../ui/query-view";
import { Empty, PageTitle, Panel, Tabs, TeamChip } from "../ui/ui";
import { ScoreTile } from "./components";
import { conferenceLabel, withFilters } from "./data";
import { groupPlayIn } from "./play-in";
import "./playoffs.css";

const rounds = [
  ["FIRST_ROUND", "First round"],
  ["CONFERENCE_SEMIFINALS", "Semifinals"],
  ["CONFERENCE_FINALS", "Conference finals"],
  ["FINALS", "Finals"],
] as const;

const paths = [
  { round: rounds[0], slots: ["1-8", "4-5", "2-7", "3-6"] },
  { round: rounds[1], slots: ["SF1", "SF2"] },
  { round: rounds[2], slots: ["CF"] },
];

function SeriesCard({
  series,
  projector,
}: {
  series: Series;
  projector: boolean;
}) {
  const id = useId();
  const teams = [
    [series.higherSeedTeam, series.higherSeed, series.higherSeedWins],
    [series.lowerSeedTeam, series.lowerSeed, series.lowerSeedWins],
  ] as const;
  return (
    <article
      className="panel series-card"
      aria-label={`${series.higherSeedTeam} versus ${series.lowerSeedTeam}`}
    >
      {teams.map(([team, seed, wins]) => (
        <div key={team} className="series-team">
          <span className="text-muted">
            <span className="sr-only">Seed </span>
            {seed ?? missing}
          </span>
          <TeamChip abbr={team} size={20} />
          <span>
            {series.revealed && series.winnerTeam === team && (
              <span role="img" aria-label="Series winner">
                <span aria-hidden="true">✓</span>
              </span>
            )}
          </span>
          <span className="sr-only">Series wins </span>
          <strong className="score">{wins}</strong>
        </div>
      ))}
      {!projector && !!series.games.length && (
        <>
          <button
            type="button"
            className="series-open"
            popoverTarget={id}
            aria-label={`View games for ${series.higherSeedTeam} versus ${series.lowerSeedTeam}`}
          />
          <div popover="auto" id={id} className="panel panel-pad series-games">
            <div className="cluster justify-between mb-3">
              <h3>
                {series.higherSeedTeam} vs {series.lowerSeedTeam}
              </h3>
              <button
                type="button"
                className="action"
                popoverTarget={id}
                popoverTargetAction="hide"
              >
                Close
              </button>
            </div>
            <div className="score-grid">
              {series.games.map((game) => (
                <ScoreTile
                  key={game.id}
                  game={game}
                  detail={
                    game.seriesGameNumber == null
                      ? "Series game"
                      : `Game ${String(game.seriesGameNumber)}`
                  }
                />
              ))}
            </div>
          </div>
        </>
      )}
    </article>
  );
}

function BracketSide({
  conference,
  prefix,
  bySlot,
  projector,
}: {
  conference: Conference;
  prefix: "E" | "W";
  bySlot: Map<string, Series>;
  projector: boolean;
}) {
  return (
    <section className="bracket-side" data-side={prefix}>
      <h3>{conferenceLabel(conference)}</h3>
      <div className="bracket-side-rounds">
        {paths.map(({ round: [key, title], slots }, column) => (
          <div
            className="bracket-round"
            key={key}
            style={
              {
                "--column": prefix === "E" ? column + 1 : paths.length - column,
              } as CSSProperties
            }
          >
            <h4 className="eyebrow">{title}</h4>
            <div
              className="bracket-slots"
              style={{ "--slots": slots.length } as CSSProperties}
            >
              {slots.map((slot) => {
                const series = bySlot.get(`${prefix}-${slot}`);
                return (
                  <div className="bracket-slot" key={slot} data-round={key}>
                    {series && (
                      <SeriesCard series={series} projector={projector} />
                    )}
                  </div>
                );
              })}
            </div>
          </div>
        ))}
      </div>
    </section>
  );
}

type BracketProps = { series: Series[] } & (
  | { projector: true }
  | {
      projector?: false;
      round: string;
      select: (round: string) => void;
    }
);

export function Bracket(props: BracketProps) {
  const { series, projector = false } = props;
  const tabsId = useId();
  const desktop = useDesktop();
  if (!series.length)
    return (
      <div className="panel">
        <Empty>
          Matchups appear when the League Office reveals the playoff round.
        </Empty>
      </div>
    );
  const bySlot = new Map(series.map((matchup) => [matchup.slot, matchup]));
  if (!props.projector && !desktop)
    return (
      <div className="grid gap-3">
        <Tabs
          id={tabsId}
          label="Playoff round"
          options={rounds}
          selected={props.round}
          select={props.select}
          className="cluster"
        />
        {rounds.map(([key]) => {
          const matchups = series.filter((item) => item.round === key);
          const [first] = matchups;
          return (
            <div
              key={key}
              role="tabpanel"
              id={`${tabsId}-panel-${key}`}
              aria-labelledby={`${tabsId}-tab-${key}`}
              tabIndex={0}
              hidden={key !== props.round}
            >
              <div className="grid gap-3">
                {!first ? (
                  <div className="panel">
                    <Empty>This round is awaiting its matchups.</Empty>
                  </div>
                ) : key === "FINALS" ? (
                  <SeriesCard series={first} projector={false} />
                ) : (
                  (["EAST", "WEST"] as const).map((conference) => {
                    const group = matchups.filter(
                      (item) => item.conference === conference,
                    );
                    return group.length ? (
                      <section key={conference} className="grid gap-3">
                        <h3>{conferenceLabel(conference)}</h3>
                        {group.map((item) => (
                          <SeriesCard
                            key={item.id}
                            series={item}
                            projector={false}
                          />
                        ))}
                      </section>
                    ) : null;
                  })
                )}
              </div>
            </div>
          );
        })}
      </div>
    );
  const finals = bySlot.get("FINALS");
  return (
    <div className={`bracket-desktop ${projector ? "bracket-projection" : ""}`}>
      <BracketSide
        conference="EAST"
        prefix="E"
        bySlot={bySlot}
        projector={projector}
      />
      <div className="bracket-final">
        <h3 className="eyebrow">The Finals</h3>
        <div className="bracket-final-slot">
          {finals && <SeriesCard series={finals} projector={projector} />}
        </div>
      </div>
      <BracketSide
        conference="WEST"
        prefix="W"
        bySlot={bySlot}
        projector={projector}
      />
    </div>
  );
}

function PlayIn({ games }: { games: Game[] }) {
  if (!games.length)
    return <Empty>The play-in field is set after the regular season.</Empty>;
  const byConference = groupPlayIn(games);
  return (
    <div className="league-columns panel-pad">
      {(["EAST", "WEST"] as const).map((conference) => (
        <section className="grid gap-2" key={conference}>
          <h3 className="text-lg">{conferenceLabel(conference)} play-in</h3>
          {byConference[conference].length ? (
            <div className="score-grid">
              {byConference[conference].map(({ game, label }) => (
                <ScoreTile key={game.id} game={game} detail={label} />
              ))}
            </div>
          ) : (
            <Empty>Matchups will appear once announced.</Empty>
          )}
        </section>
      ))}
    </div>
  );
}

export function PublicBracket({ series }: { series: Series[] }) {
  const [params, setParams] = useSearchParams();
  const round =
    rounds.find(([key]) => key === params.get("round"))?.[0] ?? rounds[0][0];
  const previous = useRef(series);
  const [announcement, setAnnouncement] = useState("");
  useEffect(() => {
    const winners = series.filter(
      (item): item is Series & { winnerTeam: string } =>
        item.revealed &&
        item.winnerTeam != null &&
        !previous.current.some(
          (old) =>
            old.id === item.id &&
            old.revealed &&
            old.winnerTeam === item.winnerTeam,
        ),
    );
    previous.current = series;
    if (winners.length)
      setAnnouncement(
        winners
          .map(
            (item) =>
              `${item.winnerTeam} won the series ${String(Math.max(item.higherSeedWins, item.lowerSeedWins))}–${String(Math.min(item.higherSeedWins, item.lowerSeedWins))}.`,
          )
          .join(" "),
      );
  }, [series]);
  return (
    <section>
      <h2 className="sr-only">Playoff bracket</h2>
      <span className="sr-only" role="status">
        {announcement}
      </span>
      <Bracket
        series={series}
        round={round}
        select={(value) => {
          setParams(withFilters(params, { round: value }));
        }}
      />
    </section>
  );
}

export function PlayoffsPage() {
  const query = useQuery("/api/playoffs", api.playoffs, publicPoll);
  return (
    <>
      <PageTitle
        title="Playoffs"
        detail={
          query.data
            ? `${seasonLabel(query.data.seasonYear)} · Play-in tournament and championship bracket`
            : undefined
        }
      />
      <QueryView query={query}>
        {({ playIn, series }) => (
          <>
            <Panel title="Play-in tournament">
              <PlayIn games={playIn} />
            </Panel>
            <PublicBracket series={series} />
          </>
        )}
      </QueryView>
    </>
  );
}
