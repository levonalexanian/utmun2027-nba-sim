import { useId, useState, type FocusEvent, type KeyboardEvent } from "react";
import { Link, useParams, useSearchParams } from "react-router";
import { api } from "../api/client";
import { gameStages as stages } from "../api/types";
import type { Box, Game, Line, Totals } from "../api/types";
import { apiUrl } from "../api/transport";
import { useQuery } from "../api/use-query";
import { decimal, missing, seasonLabel, signed, words } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { useDesktop } from "../ui/media";
import { publicPoll } from "../ui/polling";
import {
  Empty,
  PageTitle,
  Panel,
  ScrollRegion,
  Tabs,
  TeamChip,
} from "../ui/ui";
import {
  PlayerLink,
  ScoreGrid,
  StandingTable,
  TeamSelect,
  scorePresentation,
} from "./components";
import {
  conferenceLabel,
  parseInteger,
  recordsByTeam,
  useStandings,
  useTeamNames,
  withFilters,
} from "./data";
import { useLeagueStatus } from "../ui/status";
import "./competition.css";

const conferenceTabs = [
  ["EAST", "Eastern"],
  ["WEST", "Western"],
] as const;

export function StandingsPage() {
  const [params, setParams] = useSearchParams();
  const view = params.get("view") === "division" ? "division" : "conference";
  const active = params.get("conference") === "WEST" ? "WEST" : "EAST";
  const setView = (view: string) => {
    setParams(withFilters(params, { view }));
  };
  const setActive = (conference: string) => {
    setParams(withFilters(params, { conference }));
  };
  const tabsId = useId();
  const desktop = useDesktop();
  const query = useStandings();
  const { names } = useTeamNames();
  return (
    <>
      <PageTitle
        title="Standings"
        detail={
          query.data && `${seasonLabel(query.data.seasonYear)} regular season`
        }
        actions={
          <div className="cluster" role="group" aria-label="Standings view">
            <button
              className="action"
              type="button"
              aria-pressed={view === "conference"}
              onClick={() => {
                setView("conference");
              }}
            >
              Conference
            </button>
            <button
              className="action"
              type="button"
              aria-pressed={view === "division"}
              onClick={() => {
                setView("division");
              }}
            >
              Division
            </button>
          </div>
        }
      />
      <QueryView query={query} rows={12}>
        {({ conferences, divisions }) => (
          <>
            {!desktop && (
              <Tabs
                id={tabsId}
                label="Conference"
                options={conferenceTabs}
                selected={active}
                select={setActive}
                className="grid grid-cols-2 gap-2"
              />
            )}
            <div className="league-columns">
              {conferences.map(({ conference, teams }) => (
                <section
                  className="stack content-start"
                  key={conference}
                  aria-label={desktop ? conferenceLabel(conference) : undefined}
                  role={desktop ? undefined : "tabpanel"}
                  id={desktop ? undefined : `${tabsId}-panel-${conference}`}
                  aria-labelledby={
                    desktop ? undefined : `${tabsId}-tab-${conference}`
                  }
                  tabIndex={desktop ? undefined : 0}
                  hidden={!desktop && conference !== active}
                >
                  {view === "conference" ? (
                    <Panel title={conferenceLabel(conference)}>
                      <StandingTable
                        caption={conferenceLabel(conference)}
                        rows={teams}
                        names={names}
                        cutoff
                      />
                    </Panel>
                  ) : (
                    divisions
                      .filter((group) => group.conference === conference)
                      .map(({ division, teams }) => (
                        <Panel
                          key={division}
                          title={`${words(division)} division`}
                        >
                          <StandingTable
                            caption={`${words(division)} division`}
                            rows={teams}
                            names={names}
                          />
                        </Panel>
                      ))
                  )}
                </section>
              ))}
            </div>
          </>
        )}
      </QueryView>
    </>
  );
}

const maxDay = 10_000;

function DayField({
  navigation,
  day,
  min,
  max,
  select,
}: {
  navigation: string;
  day: number | undefined;
  min: number;
  max: number;
  select: (day: number) => string;
}) {
  const [draft, setDraft] = useState<string>();
  const [submitted, setSubmitted] = useState<{
    navigation: string;
    day: number;
  }>();
  const [previousNavigation, setPreviousNavigation] = useState(navigation);
  if (previousNavigation !== navigation) {
    setPreviousNavigation(navigation);
    if (navigation !== submitted?.navigation) setDraft(undefined);
    setSubmitted(undefined);
  }
  const selectedDay = submitted?.day ?? day;
  const parsed =
    draft === undefined ? selectedDay : parseInteger(draft, min, max);
  function commit(step = 0) {
    setDraft(undefined);
    if (parsed !== undefined && (step || draft !== undefined)) {
      const selected = parsed + step;
      const next = select(selected);
      setSubmitted(
        next === navigation ? undefined : { day: selected, navigation: next },
      );
    }
  }
  function onKeyDown(event: KeyboardEvent<HTMLInputElement>) {
    if (event.key === "Enter") commit();
    if (event.key === "Escape") setDraft(undefined);
  }
  function onBlur(event: FocusEvent<HTMLElement>) {
    if (
      !event.currentTarget
        .closest('[role="group"]')
        ?.contains(event.relatedTarget)
    )
      commit();
  }
  return (
    <div className="flex items-end gap-2" role="group" aria-label="Day stepper">
      <button
        className="action size-11"
        type="button"
        aria-label="Previous day"
        disabled={parsed === undefined || parsed <= min}
        onClick={() => {
          commit(-1);
        }}
        onBlur={onBlur}
      >
        ←
      </button>
      <label className="form-label w-24">
        Day
        <input
          className="field"
          type="number"
          min={min}
          max={max}
          value={draft ?? selectedDay ?? ""}
          onChange={(event) => {
            setDraft(event.currentTarget.value);
          }}
          onKeyDown={onKeyDown}
          onBlur={onBlur}
        />
      </label>
      <button
        className="action size-11"
        type="button"
        aria-label="Next day"
        disabled={parsed === undefined || parsed >= max}
        onClick={() => {
          commit(1);
        }}
        onBlur={onBlur}
      >
        →
      </button>
    </div>
  );
}

export function SchedulePage() {
  const [params, setParams] = useSearchParams();
  const from = parseInteger(params.get("fromDay"), 1, maxDay);
  const to = parseInteger(params.get("toDay"), 1, maxDay);
  const range =
    from !== undefined && to !== undefined && from <= to
      ? { from, to }
      : undefined;
  const team = params.get("team") ?? "";
  const stage = stages.find((stage) => stage === params.get("stage"));
  const season = parseInteger(params.get("season"), 2026, 9999);
  const dayParam = parseInteger(params.get("day"), 1, maxDay);
  const min = range?.from ?? 1;
  const max = range?.to ?? maxDay;
  const requestedDay = range
    ? Math.min(max, Math.max(min, dayParam ?? min))
    : dayParam;
  const teams = useTeamNames();
  const { status } = useLeagueStatus();
  const filters = {
    day: requestedDay,
    team: requestedDay === undefined ? undefined : team,
    stage,
    season,
  };
  const query = useQuery(
    apiUrl("/schedule", filters),
    (signal) => api.schedule(filters, signal),
    publicPoll,
  );
  const day = requestedDay ?? query.data?.day ?? undefined;
  const standings = useStandings(season);
  const records =
    standings.data?.seasonYear === query.data?.seasonYear
      ? recordsByTeam(standings.data)
      : undefined;
  function change(key: string, value: string | number) {
    const next = withFilters(params, { [key]: value });
    setParams(next);
    return next.toString();
  }
  const allDays = withFilters(params, {
    fromDay: undefined,
    toDay: undefined,
    day,
  });
  return (
    <>
      <PageTitle
        title="Schedule"
        detail={[
          query.data && seasonLabel(query.data.seasonYear),
          range
            ? `Simulation results · Days ${String(range.from)}–${String(range.to)}`
            : "Matchups and results by simulation day.",
        ]
          .filter(Boolean)
          .join(" · ")}
        actions={
          <div className="cluster">
            {range && (
              <Link className="action" to={`/schedule?${allDays}`}>
                All days
              </Link>
            )}
            {season && season !== status?.seasonYear && (
              <Link
                className="action"
                to={`/schedule?${withFilters(params, {
                  season: undefined,
                  day: undefined,
                  fromDay: undefined,
                  toDay: undefined,
                })}`}
              >
                Current season
              </Link>
            )}
          </div>
        }
      />
      <div className="panel panel-pad flex flex-wrap items-end gap-3">
        <DayField
          navigation={params.toString()}
          day={day}
          min={min}
          max={max}
          select={(value) => change("day", value)}
        />
        <TeamSelect
          {...teams}
          value={team}
          onChange={(value) => {
            change("team", value);
          }}
        />
        <label className="form-label">
          Stage
          <select
            className="field"
            value={stage ?? ""}
            onChange={(event) => {
              change("stage", event.target.value);
            }}
          >
            <option value="">All stages</option>
            {stages.map((item) => (
              <option key={item} value={item}>
                {words(item)}
              </option>
            ))}
          </select>
        </label>
      </div>
      <QueryView query={query}>
        {(schedule) => {
          const filterDay = requestedDay === undefined && team;
          if (
            filterDay &&
            (schedule.nextOffset !== null ||
              (teams.data && !Object.hasOwn(teams.names, team)) ||
              teams.error)
          ) {
            return (
              <TeamSchedule
                day={day}
                season={schedule.seasonYear}
                stage={stage}
                team={team}
                records={records}
              />
            );
          }
          const games = filterDay
            ? schedule.games.filter(
                (game) => game.homeTeam === team || game.awayTeam === team,
              )
            : schedule.games;
          return <Matchups games={games} records={records} />;
        }}
      </QueryView>
    </>
  );
}

type Records = ReturnType<typeof recordsByTeam> | undefined;

function TeamSchedule({
  records,
  ...filters
}: {
  day?: number | undefined;
  season: number;
  stage?: Game["stage"] | undefined;
  team: string;
  records: Records;
}) {
  const query = useQuery(
    apiUrl("/schedule", filters),
    (signal) => api.schedule(filters, signal),
    publicPoll,
  );
  return (
    <QueryView query={query}>
      {({ games }) => <Matchups games={games} records={records} />}
    </QueryView>
  );
}

function Matchups({ games, records }: { games: Game[]; records: Records }) {
  return games.length ? (
    <ScoreGrid games={games} records={records} />
  ) : (
    <div className="panel">
      <Empty>No games are scheduled for these filters.</Empty>
    </div>
  );
}

type GameTotals = Totals & { plusMinus: number };

const statColumns = [
  ["MIN", (line) => decimal(line.minutes)],
  ["PTS", (line) => line.points],
  ["REB", (line) => line.rebounds],
  ["AST", (line) => line.assists],
  ["STL", (line) => line.steals],
  ["BLK", (line) => line.blocks],
  ["TOV", (line) => line.turnovers],
  [
    "FG",
    (line) =>
      `${String(line.fieldGoalsMade)}-${String(line.fieldGoalsAttempted)}`,
  ],
  [
    "3PT",
    (line) => `${String(line.threesMade)}-${String(line.threesAttempted)}`,
  ],
  [
    "FT",
    (line) =>
      `${String(line.freeThrowsMade)}-${String(line.freeThrowsAttempted)}`,
  ],
  ["PF", (line) => line.fouls],
  [
    "+/−",
    (line) => (
      <span
        className={
          line.plusMinus > 0
            ? "text-win"
            : line.plusMinus < 0
              ? "text-loss"
              : ""
        }
      >
        {signed(line.plusMinus)}
      </span>
    ),
  ],
] satisfies [string, (line: GameTotals) => React.ReactNode][];

function statsCells(line: GameTotals) {
  return statColumns.map(([label, cell]) => (
    <td className="number" key={label}>
      {cell(line)}
    </td>
  ));
}

function BoxScore({ box, margin }: { box: Box; margin: number }) {
  const groups = [
    ["Starters", box.lines.filter((line) => line.isStarter)],
    ["Bench", box.lines.filter((line) => !line.isStarter)],
  ] satisfies [string, Line[]][];
  return (
    <Panel title={`${box.team} box score`}>
      <ScrollRegion
        className="table-scroll table-scroll-long"
        label={`${box.team} box score`}
      >
        <table className="stats-table">
          <caption className="sr-only">
            {box.team} player stats and team totals
          </caption>
          <thead>
            <tr>
              <th scope="col" className="pinned">
                Player
              </th>
              {statColumns.map(([label]) => (
                <th key={label} scope="col" className="number">
                  {label}
                </th>
              ))}
            </tr>
          </thead>
          {groups
            .filter(([, lines]) => lines.length)
            .map(([label, lines]) => (
              <tbody key={label}>
                <tr className="group-row">
                  <th scope="rowgroup" colSpan={statColumns.length + 1}>
                    <span className="sticky left-2 inline-block">{label}</span>
                  </th>
                </tr>
                {lines.map((line) => (
                  <tr key={line.playerSlug}>
                    <th scope="row" className="pinned">
                      <PlayerLink
                        slug={line.playerSlug}
                        name={line.playerName}
                      />
                      {line.dnpReason && (
                        <span className="block text-muted pb-2">
                          DNP · {line.dnpReason}
                        </span>
                      )}
                    </th>
                    {line.dnpReason ? (
                      <td colSpan={statColumns.length} />
                    ) : (
                      statsCells(line)
                    )}
                  </tr>
                ))}
              </tbody>
            ))}
          {box.totals && (
            <tfoot>
              <tr className="font-semibold">
                <th scope="row" className="pinned">
                  Team totals
                </th>
                {statsCells({ ...box.totals, plusMinus: margin })}
              </tr>
            </tfoot>
          )}
        </table>
      </ScrollRegion>
    </Panel>
  );
}

function GameScorebug({
  game,
  names,
}: {
  game: Game;
  names: Record<string, string>;
}) {
  const rows = [
    [game.awayTeam, game.awayScore, "Away", game.homeScore],
    [game.homeTeam, game.homeScore, "Home", game.awayScore],
  ] as const;
  const { final, status, label } = scorePresentation(game);
  return (
    <div className="panel game-scorebug" role="group" aria-label={label}>
      {rows.map(([abbr, score, location, opponent], index) => (
        <div
          key={abbr}
          className={`game-scorebug-team ${index === 1 ? "game-scorebug-home" : ""}`}
        >
          <Link to={`/teams/${abbr}`} className="game-scorebug-name">
            <TeamChip abbr={abbr} size={40} />
            <div>
              <span className="eyebrow">{location}</span>
              <strong className="display block text-[18px] sm:text-[24px]">
                {names[abbr] ?? abbr}
              </strong>
            </div>
          </Link>
          {final && (
            <strong
              className={`display game-scorebug-score ${score !== null && opponent !== null && score < opponent ? "text-muted" : ""}`}
            >
              {score ?? missing}
            </strong>
          )}
        </div>
      ))}
      <span className="game-scorebug-status eyebrow">{status}</span>
    </div>
  );
}

export function GamePage() {
  const { id = "" } = useParams();
  const { names } = useTeamNames();
  const query = useQuery(
    apiUrl(`/games/${encodeURIComponent(id)}`),
    (signal) => api.game(id, signal),
    publicPoll,
  );
  const game = query.data?.game;
  return (
    <>
      <PageTitle
        title={game ? `${game.awayTeam} at ${game.homeTeam}` : "Box score"}
        detail={
          game &&
          `${seasonLabel(game.seasonYear)} · ${words(game.stage)} · Day ${String(game.day)}`
        }
        actions={
          game && (
            <Link
              to={`/schedule?day=${String(game.day)}&season=${String(game.seasonYear)}`}
              className="action"
            >
              Day {game.day} schedule
            </Link>
          )
        }
      />
      <QueryView query={query}>
        {({ game, home, away, injuries }) => (
          <>
            <GameScorebug game={game} names={names} />
            {scorePresentation(game).final &&
            game.awayScore !== null &&
            game.homeScore !== null ? (
              <>
                <BoxScore box={away} margin={game.awayScore - game.homeScore} />
                <BoxScore box={home} margin={game.homeScore - game.awayScore} />
                <Panel title="Injuries">
                  {injuries.length ? (
                    <ul className="panel-pad space-y-2">
                      {injuries.map((injury) => (
                        <li key={injury.playerSlug}>
                          <PlayerLink
                            className="underline inline-flex min-h-11 items-center"
                            slug={injury.playerSlug}
                            name={injury.playerName}
                          />{" "}
                          · {injury.description} · {injury.gamesOut}{" "}
                          {injury.gamesOut === 1 ? "game" : "games"} out
                        </li>
                      ))}
                    </ul>
                  ) : (
                    <Empty>No injuries were reported for this game.</Empty>
                  )}
                </Panel>
              </>
            ) : (
              <div className="panel">
                <Empty>
                  Box scores appear after the league releases the final result.
                </Empty>
              </div>
            )}
          </>
        )}
      </QueryView>
    </>
  );
}
