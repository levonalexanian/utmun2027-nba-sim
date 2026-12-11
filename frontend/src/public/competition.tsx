import { useId, useState } from "react";
import { Link, useParams, useSearchParams } from "react-router";
import { api } from "../api/client";
import type { Box, Game, Line } from "../api/types";
import { apiUrl } from "../api/transport";
import { useQuery } from "../api/use-query";
import { decimal, missing, seasonLabel, signed, words } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { useLeagueStatus } from "../ui/status";
import { Empty, PageTitle, Panel, Tabs, TeamChip } from "../ui/ui";
import { PlayerLink, ScoreGrid, StandingTable, TeamSelect, groupLabel, publicPoll } from "./components";

export function useTeams() {
  const query = useQuery("/api/teams", api.teams);
  const names = Object.fromEntries(query.data?.map((team) => [team.abbreviation, team.name]) ?? []);
  return { ...query, names };
}

const conferenceTabs = [["EAST", "Eastern"], ["WEST", "Western"]] as const;

export function StandingsPage() {
  const [view, setView] = useState<"conference" | "division">("conference");
  const [active, setActive] = useState("EAST");
  const tabsId = useId();
  const query = useQuery("/api/standings", api.standings, publicPoll);
  const { names } = useTeams();
  return <>
    <PageTitle title="Standings" detail={query.data && `${seasonLabel(query.data.seasonYear)} regular season`} actions={
      <div className="cluster" role="group" aria-label="Standings view">
        <button className="action" type="button" aria-pressed={view === "conference"} onClick={() => setView("conference")}>Conference</button>
        <button className="action" type="button" aria-pressed={view === "division"} onClick={() => setView("division")}>Division</button>
      </div>
    } />
    <QueryView query={query} rows={12}>{({ conferences, divisions }) => <>
      <Tabs id={tabsId} label="Conference" options={conferenceTabs} selected={active} select={setActive}
        className="grid grid-cols-2 gap-2 lg:hidden" />
      <div className="league-columns">
        {conferences.map(({ conference, teams }) => <div className={`stack content-start ${conference !== active ? "hidden lg:grid" : ""}`} key={conference}
          role="tabpanel" id={`${tabsId}-panel-${conference}`} aria-labelledby={`${tabsId}-tab-${conference}`} tabIndex={0}>
          {view === "conference" ? <Panel title={groupLabel(conference)}>
            <StandingTable caption={groupLabel(conference)} rows={teams} names={names} />
          </Panel> : divisions.filter((group) => group.conference === conference).map(({ division, teams }) =>
            <Panel key={division} title={groupLabel(conference, division)}>
              <StandingTable caption={groupLabel(conference, division)} rows={teams} names={names} divide={false} />
            </Panel>)}
        </div>)}
      </div>
    </>}</QueryView>
  </>;
}

function parseDay(value: string | null) {
  const day = Number(value);
  return Number.isSafeInteger(day) && day > 0 ? day : undefined;
}

export function SchedulePage() {
  const [params, setParams] = useSearchParams();
  const { status } = useLeagueStatus();
  const from = parseDay(params.get("fromDay"));
  const to = parseDay(params.get("toDay"));
  const range = from && to && from <= to ? { from, to } : undefined;
  const team = params.get("team") ?? "";
  const stage = params.get("stage") ?? "";
  const dayParam = parseDay(params.get("day"));
  const requestedDay = range ? Math.min(range.to, Math.max(range.from, dayParam ?? range.from)) : dayParam;
  const { names } = useTeams();
  const filteredDay = requestedDay ?? (team ? Math.max(1, status?.simDay ?? 1) : undefined);
  const filters = { day: filteredDay, team, stage };
  const query = useQuery(apiUrl("/schedule", filters), (signal) => api.schedule(filters, signal), publicPoll);
  const day = requestedDay ?? query.data?.day ?? Math.max(1, status?.simDay ?? 1);
  const standings = useQuery("/api/standings", api.standings, publicPoll);
  const records = Object.fromEntries(standings.data?.conferences.flatMap(({ teams }) => teams.map((row) => [row.team, row])) ?? []);
  function change(key: string, value: string | number) {
    const next = new URLSearchParams(params);
    if (value) next.set(key, String(value)); else next.delete(key);
    if (key === "team" && value && !next.has("day")) next.set("day", String(day));
    setParams(next);
  }
  return <>
    <PageTitle title="Schedule" detail={range ? `Simulation results · Days ${range.from}–${range.to}` : "Matchups and results by simulation day."}
      actions={range && <Link className="action" to={`/schedule?day=${day}`}>All days</Link>} />
    <div className="panel panel-pad flex flex-wrap items-end gap-3">
      <div className="cluster flex-nowrap" aria-label="Day stepper">
        <button className="action" type="button" aria-label="Previous day" disabled={day <= (range?.from ?? 1)} onClick={() => change("day", day - 1)}>←</button>
        <label className="form-label w-24">Day
          <input className="field" type="number" min={range?.from ?? 1} max={range?.to} value={day} onChange={(event) => {
            const next = event.target.valueAsNumber;
            if (Number.isSafeInteger(next) && next >= (range?.from ?? 1) && next <= (range?.to ?? Infinity)) change("day", next);
          }} />
        </label>
        <button className="action" type="button" aria-label="Next day" disabled={range !== undefined && day >= range.to} onClick={() => change("day", day + 1)}>→</button>
      </div>
      <TeamSelect names={names} value={team} onChange={(value) => change("team", value)} />
      <label className="form-label">Stage<select className="field" value={stage} onChange={(event) => change("stage", event.target.value)}>
        <option value="">All stages</option>
        {["REGULAR_SEASON", "PLAY_IN", "PLAYOFFS"].map((item) => <option key={item} value={item}>{words(item)}</option>)}
      </select></label>
    </div>
    <QueryView query={query}>{({ games }) => <ScoreGrid games={games} records={records} />}</QueryView>
  </>;
}

const statColumns = [
  ["MIN", (line) => decimal(line.minutes)], ["PTS", (line) => line.points], ["REB", (line) => line.rebounds],
  ["AST", (line) => line.assists], ["STL", (line) => line.steals], ["BLK", (line) => line.blocks],
  ["TOV", (line) => line.turnovers], ["FG", (line) => `${line.fieldGoalsMade}-${line.fieldGoalsAttempted}`],
  ["3PT", (line) => `${line.threesMade}-${line.threesAttempted}`], ["FT", (line) => `${line.freeThrowsMade}-${line.freeThrowsAttempted}`],
  ["PF", (line) => line.fouls],
  ["+/−", (line) => <span className={line.plusMinus > 0 ? "text-win" : line.plusMinus < 0 ? "text-loss" : ""}>{signed(line.plusMinus)}</span>],
] satisfies [string, (line: NonNullable<Box["totals"]>) => React.ReactNode][];

function statsCells(line: NonNullable<Box["totals"]>) {
  return statColumns.map(([label, cell]) => <td className="number" key={label}>{cell(line)}</td>);
}

function BoxScore({ box }: { box: Box }) {
  const groups = [["Starters", box.lines.filter((line) => line.isStarter)], ["Bench", box.lines.filter((line) => !line.isStarter)]] satisfies [string, Line[]][];
  return <Panel title={`${box.team} box score`}>
    <div className="table-scroll" role="region" aria-label={`${box.team} box score`} tabIndex={0}>
      <table className="stats-table">
        <caption className="sr-only">{box.team} player stats and team totals</caption>
        <thead><tr><th scope="col" className="pinned">Player</th>
          {statColumns.map(([label]) => <th key={label} scope="col" className="number">{label}</th>)}</tr></thead>
        {groups.filter(([, lines]) => lines.length).map(([label, lines]) => <tbody key={label}>
          <tr className="group-row"><th scope="rowgroup" colSpan={13}>{label}</th></tr>
          {lines.map((line) => <tr key={line.playerSlug}>
            <th scope="row" className="pinned"><PlayerLink slug={line.playerSlug} name={line.playerName} /></th>
            {line.dnpReason ? <td colSpan={12} className="text-muted">DNP · {line.dnpReason}</td> : statsCells(line)}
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
  const final = game.status === "FINAL" && game.revealed;
  return <div className="panel game-scorebug">
    {rows.map(([abbr, score, location, opponent], index) => <div key={abbr} className={`game-scorebug-team ${index === 1 ? "game-scorebug-home" : ""}`}>
      <Link to={`/teams/${abbr}`} className="game-scorebug-name"><TeamChip abbr={abbr} size={40} />
        <div><span className="eyebrow">{location}</span><strong className="display block text-[24px]">{names[abbr] ?? abbr}</strong></div>
      </Link>
      {final && <strong className={`display game-scorebug-score ${score !== null && opponent !== null && score < opponent ? "text-muted" : ""}`}>{score ?? missing}</strong>}
    </div>)}
    <span className="game-scorebug-status eyebrow">{final ? game.overtimePeriods ? "Final · OT" : "Final" : "Scheduled"}</span>
  </div>;
}

export function GamePage() {
  const { id = "" } = useParams();
  const { names } = useTeams();
  const query = useQuery(apiUrl(`/games/${encodeURIComponent(id)}`), (signal) => api.game(id, signal), publicPoll);
  return <QueryView query={query}>{({ game, home, away, injuries }) => <>
    <PageTitle title={`${game.awayTeam} at ${game.homeTeam}`} detail={`${seasonLabel(game.seasonYear)} · ${words(game.stage)} · Day ${game.day}`}
      actions={<Link to={`/schedule?day=${game.day}`} className="action">Day {game.day} schedule</Link>} />
    <GameScorebug game={game} names={names} />
    {game.status === "FINAL" && game.revealed ? <>
      <BoxScore box={away} /><BoxScore box={home} />
      <Panel title="Injuries">{injuries.length ? <ul className="panel-pad space-y-2">{injuries.map((injury) =>
        <li key={injury.playerSlug}><PlayerLink className="underline" slug={injury.playerSlug} name={injury.playerName ??
          [...away.lines, ...home.lines].find((line) => line.playerSlug === injury.playerSlug)?.playerName} /> · {injury.description} · {injury.gamesOut} games out</li>)}</ul> : <Empty>No injuries were reported for this game.</Empty>}</Panel>
    </> : <div className="panel"><Empty>Box scores appear after the league releases the final result.</Empty></div>}
  </>}</QueryView>;
}
