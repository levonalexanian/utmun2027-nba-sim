import { useEffect, useId, useState, type KeyboardEvent } from "react";
import { Link, useParams, useSearchParams } from "react-router";
import { api } from "../api/client";
import type { Box, Game, Line, Totals } from "../api/types";
import { apiUrl } from "../api/transport";
import { useQuery } from "../api/use-query";
import { decimal, missing, seasonLabel, signed, words } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { useDesktop } from "../ui/media";
import { publicPoll } from "../ui/polling";
import { Empty, PageTitle, Panel, Tabs, TeamChip, usePageTitle } from "../ui/ui";
import { PlayerLink, ScoreGrid, StandingTable, TeamSelect, scorePresentation } from "./components";
import { conferenceLabel, parseInteger, recordsByTeam, useStandings, useTeamNames, withFilters } from "./data";
import "./competition.css";

export { useTeamNames as useTeams } from "./data";

const conferenceTabs = [["EAST", "Eastern"], ["WEST", "Western"]] as const;

export function StandingsPage() {
  const [view, setView] = useState<"conference" | "division">("conference");
  const [active, setActive] = useState("EAST");
  const tabsId = useId();
  const desktop = useDesktop();
  const query = useQuery("/api/standings", api.standings, publicPoll);
  const { names } = useTeamNames();
  return <>
    <PageTitle title="Standings" detail={query.data && `${seasonLabel(query.data.seasonYear)} regular season`} actions={
      <div className="cluster" role="group" aria-label="Standings view">
        <button className="action" type="button" aria-pressed={view === "conference"} onClick={() => setView("conference")}>Conference</button>
        <button className="action" type="button" aria-pressed={view === "division"} onClick={() => setView("division")}>Division</button>
      </div>
    } />
    <QueryView query={query} rows={12}>{({ conferences, divisions }) => <>
      {!desktop && <Tabs id={tabsId} label="Conference" options={conferenceTabs} selected={active} select={setActive}
        className="grid grid-cols-2 gap-2" />}
      <div className="league-columns">
        {conferences.map(({ conference, teams }) => <section className="stack content-start" key={conference}
          aria-label={desktop ? conferenceLabel(conference) : undefined}
          role={desktop ? undefined : "tabpanel"} id={desktop ? undefined : `${tabsId}-panel-${conference}`}
          aria-labelledby={desktop ? undefined : `${tabsId}-tab-${conference}`}
          tabIndex={desktop ? undefined : 0} hidden={!desktop && conference !== active}>
          {view === "conference" ? <Panel title={conferenceLabel(conference)}>
            <StandingTable caption={conferenceLabel(conference)} rows={teams} names={names} cutoff />
          </Panel> : divisions.filter((group) => group.conference === conference).map(({ division, teams }) =>
            <Panel key={division} title={`${words(division)} division`}>
              <StandingTable caption={`${words(division)} division`} rows={teams} names={names} />
            </Panel>)}
        </section>)}
      </div>
    </>}</QueryView>
  </>;
}

const maxDay = 10_000;
const stages = ["REGULAR_SEASON", "PLAY_IN", "PLAYOFFS"];

function DayField({ day, min, max, select }: { day: number | undefined; min: number; max: number; select: (day: number) => void }) {
  const [draft, setDraft] = useState<string>();
  useEffect(() => { setDraft(undefined); }, [day, min, max]);
  function commit() {
    if (draft === undefined) return;
    const next = parseInteger(draft, min, max);
    if (next !== undefined && next !== day) select(next);
    setDraft(undefined);
  }
  function onKeyDown(event: KeyboardEvent<HTMLInputElement>) {
    if (event.key === "Enter") commit();
    if (event.key === "Escape") setDraft(undefined);
  }
  return <label className="form-label w-24">Day
    <input className="field" type="number" min={min} max={max} value={draft ?? day ?? ""}
      onChange={(event) => setDraft(event.currentTarget.value)} onBlur={commit} onKeyDown={onKeyDown} />
  </label>;
}

export function SchedulePage() {
  const [params, setParams] = useSearchParams();
  const from = parseInteger(params.get("fromDay"), 1, maxDay);
  const to = parseInteger(params.get("toDay"), 1, maxDay);
  const range = from !== undefined && to !== undefined && from <= to ? { from, to } : undefined;
  const team = params.get("team") ?? "";
  const stage = stages.find((stage) => stage === params.get("stage"));
  const season = parseInteger(params.get("season"), 2026, 9999);
  const dayParam = parseInteger(params.get("day"), 1, maxDay);
  const min = range?.from ?? 1;
  const max = range?.to ?? maxDay;
  const requestedDay = range ? Math.min(max, Math.max(min, dayParam ?? min)) : dayParam;
  const teams = useTeamNames();
  const filters = { day: requestedDay, team, stage, season };
  const query = useQuery(apiUrl("/schedule", filters), async (signal) => {
    if (requestedDay !== undefined || !team) return api.schedule(filters, signal);
    const schedule = await api.schedule({ stage, season }, signal);
    return schedule.day === null ? schedule : api.schedule({ ...filters, day: schedule.day, season: schedule.seasonYear }, signal);
  }, publicPoll);
  const day = requestedDay ?? query.data?.day ?? undefined;
  const standings = useStandings(season);
  const records = standings.data?.seasonYear === query.data?.seasonYear ? recordsByTeam(standings.data) : undefined;
  function change(key: string, value: string | number) {
    setParams(withFilters(params, { [key]: value }));
  }
  const allDays = withFilters(params, { fromDay: undefined, toDay: undefined, day });
  return <>
    <PageTitle title="Schedule" detail={range ? `Simulation results · Days ${range.from}–${range.to}` : "Matchups and results by simulation day."}
      actions={range && <Link className="action" to={`/schedule?${allDays}`}>All days</Link>} />
    <div className="panel panel-pad flex flex-wrap items-end gap-3">
      <div className="cluster flex-nowrap" aria-label="Day stepper">
        <button className="action" type="button" aria-label="Previous day" disabled={day === undefined || day <= min} onClick={() => day !== undefined && change("day", day - 1)}>←</button>
        <DayField day={day} min={min} max={max} select={(value) => change("day", value)} />
        <button className="action" type="button" aria-label="Next day" disabled={day === undefined || day >= max} onClick={() => day !== undefined && change("day", day + 1)}>→</button>
      </div>
      <TeamSelect {...teams} value={team} onChange={(value) => change("team", value)} />
      <label className="form-label">Stage<select className="field" value={stage ?? ""} onChange={(event) => change("stage", event.target.value)}>
        <option value="">All stages</option>
        {stages.map((item) => <option key={item} value={item}>{words(item)}</option>)}
      </select></label>
    </div>
    <QueryView query={query}>{({ games }) => games.length ? <ScoreGrid games={games} records={records} /> :
      <div className="panel"><Empty>No games are scheduled for these filters.</Empty></div>}</QueryView>
  </>;
}

type GameTotals = Totals & { plusMinus: number };

const statColumns = [
  ["MIN", (line) => decimal(line.minutes)], ["PTS", (line) => line.points], ["REB", (line) => line.rebounds],
  ["AST", (line) => line.assists], ["STL", (line) => line.steals], ["BLK", (line) => line.blocks],
  ["TOV", (line) => line.turnovers], ["FG", (line) => `${line.fieldGoalsMade}-${line.fieldGoalsAttempted}`],
  ["3PT", (line) => `${line.threesMade}-${line.threesAttempted}`], ["FT", (line) => `${line.freeThrowsMade}-${line.freeThrowsAttempted}`],
  ["PF", (line) => line.fouls],
  ["+/−", (line) => <span className={line.plusMinus > 0 ? "text-win" : line.plusMinus < 0 ? "text-loss" : ""}>{signed(line.plusMinus)}</span>],
] satisfies [string, (line: GameTotals) => React.ReactNode][];

function statsCells(line: GameTotals) {
  return statColumns.map(([label, cell]) => <td className="number" key={label}>{cell(line)}</td>);
}

function BoxScore({ box }: { box: Box }) {
  const groups = [["Starters", box.lines.filter((line) => line.isStarter)], ["Bench", box.lines.filter((line) => !line.isStarter)]] satisfies [string, Line[]][];
  return <Panel title={`${box.team} box score`}>
    <div className="table-scroll table-scroll-long" role="region" aria-label={`${box.team} box score`} tabIndex={0}>
      <table className="stats-table">
        <caption className="sr-only">{box.team} player stats and team totals</caption>
        <thead><tr><th scope="col" className="pinned">Player</th>
          {statColumns.map(([label]) => <th key={label} scope="col" className="number">{label}</th>)}</tr></thead>
        {groups.filter(([, lines]) => lines.length).map(([label, lines]) => <tbody key={label}>
          <tr className="group-row"><th scope="rowgroup" colSpan={statColumns.length + 1}>{label}</th></tr>
          {lines.map((line) => <tr key={line.playerSlug}>
            <th scope="row" className="pinned"><PlayerLink slug={line.playerSlug} name={line.playerName} /></th>
            {line.dnpReason ? <td colSpan={statColumns.length} className="text-muted">DNP · {line.dnpReason}</td> : statsCells(line)}
          </tr>)}
        </tbody>)}
        {box.totals && <tfoot><tr className="font-semibold"><th scope="row" className="pinned">Team totals</th>{statsCells(box.totals)}</tr></tfoot>}
      </table>
    </div>
  </Panel>;
}

function GameScorebug({ game, names }: { game: Game; names: Record<string, string> }) {
  const rows = [
    [game.awayTeam, game.awayScore, "Away", game.homeScore],
    [game.homeTeam, game.homeScore, "Home", game.awayScore],
  ] as const;
  const { final, status, label } = scorePresentation(game);
  return <div className="panel game-scorebug" role="group" aria-label={label}>
    {rows.map(([abbr, score, location, opponent], index) => <div key={abbr} className={`game-scorebug-team ${index === 1 ? "game-scorebug-home" : ""}`}>
      <Link to={`/teams/${abbr}`} className="game-scorebug-name"><TeamChip abbr={abbr} size={40} />
        <div><span className="eyebrow">{location}</span><strong className="display block text-[24px]">{names[abbr] ?? abbr}</strong></div>
      </Link>
      {final && <strong className={`display game-scorebug-score ${score !== null && opponent !== null && score < opponent ? "text-muted" : ""}`}>{score ?? missing}</strong>}
    </div>)}
    <span className="game-scorebug-status eyebrow">{status}</span>
  </div>;
}

export function GamePage() {
  const { id = "" } = useParams();
  const { names } = useTeamNames();
  const query = useQuery(apiUrl(`/games/${encodeURIComponent(id)}`), (signal) => api.game(id, signal), publicPoll);
  const game = query.data?.game;
  usePageTitle(game ? `${game.awayTeam} at ${game.homeTeam}` : "Box score");
  return <QueryView query={query}>{({ game, home, away, injuries }) => {
    const recordedNames = injuries.some((injury) => !injury.playerName)
      ? new Map([...away.lines, ...home.lines].map((line) => [line.playerSlug, line.playerName]))
      : undefined;
    return <>
    <PageTitle title={`${game.awayTeam} at ${game.homeTeam}`} detail={`${seasonLabel(game.seasonYear)} · ${words(game.stage)} · Day ${game.day}`}
      actions={<Link to={`/schedule?day=${game.day}&season=${game.seasonYear}`} className="action">Day {game.day} schedule</Link>} />
    <GameScorebug game={game} names={names} />
    {scorePresentation(game).final ? <>
      <BoxScore box={away} /><BoxScore box={home} />
      <Panel title="Injuries">{injuries.length ? <ul className="panel-pad space-y-2">{injuries.map((injury) =>
        <li key={injury.playerSlug}><PlayerLink className="underline" slug={injury.playerSlug} name={injury.playerName ?? recordedNames?.get(injury.playerSlug)} /> · {injury.description} · {injury.gamesOut} games out</li>)}</ul> : <Empty>No injuries were reported for this game.</Empty>}</Panel>
    </> : <div className="panel"><Empty>Box scores appear after the league releases the final result.</Empty></div>}
    </>;
  }}</QueryView>;
}
