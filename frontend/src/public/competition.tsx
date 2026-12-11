import { useState } from "react";
import { Link, useParams, useSearchParams } from "react-router";
import { api } from "../api/client";
import type { Box, Game, Line } from "../api/types";
import { useQuery } from "../api/use-query";
import { decimal, missing, seasonLabel, signed, words } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { useLeagueStatus } from "../ui/status";
import { Empty, PageTitle, Panel, TeamChip } from "../ui/ui";
import { ScoreGrid, StandingTable, TeamSelect, groupLabel, publicPoll } from "./components";

export function useTeams() {
  const query = useQuery("teams", api.teams);
  const names = Object.fromEntries(query.data?.map((team) => [team.abbreviation, team.name]) ?? []);
  return { ...query, names };
}

export function StandingsPage() {
  const [view, setView] = useState<"conference" | "division">("conference");
  const [active, setActive] = useState("EAST");
  const query = useQuery("standings", api.standings, publicPoll, 250);
  const { names } = useTeams();
  return <>
    <PageTitle title="Standings" detail={query.data && `${seasonLabel(query.data.seasonYear)} regular season`} actions={
      <div className="cluster" role="group" aria-label="Standings view">
        <button className="action" type="button" aria-pressed={view === "conference"} onClick={() => setView("conference")}>Conference</button>
        <button className="action" type="button" aria-pressed={view === "division"} onClick={() => setView("division")}>Division</button>
      </div>
    } />
    <QueryView query={query} rows={12}>{({ conferences, divisions }) => <>
      <div className="grid grid-cols-2 gap-2 lg:hidden" role="group" aria-label="Conference">
        {[["EAST", "Eastern"], ["WEST", "Western"]].map(([key, label]) =>
          <button className="action" key={key} type="button" aria-pressed={active === key} onClick={() => setActive(key)}>{label}</button>)}
      </div>
      <div className="league-columns">
        {conferences.map(({ conference, teams }) => <div className={`stack content-start ${conference !== active ? "hidden lg:grid" : ""}`} key={conference}>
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

export function SchedulePage() {
  const [params, setParams] = useSearchParams();
  const { status } = useLeagueStatus();
  const dayParam = Number(params.get("day"));
  const team = params.get("team") ?? "";
  const stage = params.get("stage") ?? "";
  const requestedDay = Number.isInteger(dayParam) && dayParam > 0 ? dayParam : undefined;
  const { names } = useTeams();
  const filteredDay = requestedDay ?? (team ? Math.max(1, status?.simDay ?? 1) : undefined);
  const query = useQuery(`schedule:${filteredDay}:${team}:${stage}`, (signal) => api.schedule({ day: filteredDay, team, stage }, signal), publicPoll, 250);
  const day = requestedDay ?? query.data?.day ?? Math.max(1, status?.simDay ?? 1);
  const standings = useQuery("schedule-standings", api.standings, publicPoll, 500);
  const records = Object.fromEntries(standings.data?.conferences.flatMap(({ teams }) => teams.map((row) => [row.team, row])) ?? []);
  function change(key: string, value: string | number) {
    const next = new URLSearchParams(params);
    if (value) next.set(key, String(value)); else next.delete(key);
    if (key === "team" && value && !next.has("day")) next.set("day", String(day));
    setParams(next);
  }
  return <>
    <PageTitle title="Schedule" detail="Matchups and results by simulation day." />
    <div className="panel panel-pad flex flex-wrap items-end gap-3">
      <div className="cluster flex-nowrap" aria-label="Day stepper">
        <button className="action" type="button" aria-label="Previous day" disabled={day <= 1} onClick={() => change("day", day - 1)}>←</button>
        <label className="form-label w-24">Day
          <input className="field" type="number" min={1} value={day} onChange={(event) => {
            const next = event.target.valueAsNumber;
            if (Number.isInteger(next) && next > 0) change("day", next);
          }} />
        </label>
        <button className="action" type="button" aria-label="Next day" onClick={() => change("day", day + 1)}>→</button>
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
            <th scope="row" className="pinned"><Link to={`/players/${line.playerSlug}`}>{line.playerName}</Link></th>
            {line.dnpReason ? <td colSpan={12} className="text-muted">DNP · {line.dnpReason}</td> : statsCells(line)}
          </tr>)}
        </tbody>)}
        {box.totals && <tfoot><tr className="font-semibold"><th scope="row" className="pinned">Team totals</th>{statsCells(box.totals)}</tr></tfoot>}
      </table>
    </div>
  </Panel>;
}

function GameScorebug({ game, names }: { game: Game; names: Record<string, string> }) {
  const rows = [[game.awayTeam, game.awayScore, "Away"], [game.homeTeam, game.homeScore, "Home"]] as const;
  const final = game.status === "FINAL" && game.revealed;
  return <div className="panel game-scorebug">
    {rows.map(([abbr, score, location], index) => <div key={abbr} className={`game-scorebug-team ${index === 1 ? "game-scorebug-home" : ""}`}>
      <Link to={`/teams/${abbr}`} className="game-scorebug-name"><TeamChip abbr={abbr} size={40} />
        <div><span className="eyebrow">{location}</span><strong className="display block text-[24px]">{names[abbr] ?? abbr}</strong></div>
      </Link>
      {final && <strong className="display game-scorebug-score">{score ?? missing}</strong>}
    </div>)}
    <span className="game-scorebug-status eyebrow">{final ? game.overtimePeriods ? "Final · OT" : "Final" : "Scheduled"}</span>
  </div>;
}

export function GamePage() {
  const { id = "" } = useParams();
  const { names } = useTeams();
  const query = useQuery(`game:${id}`, (signal) => api.game(id, signal), publicPoll, 250);
  return <QueryView query={query}>{({ game, home, away, injuries }) => <>
    <PageTitle title={`${game.awayTeam} at ${game.homeTeam}`} detail={`${seasonLabel(game.seasonYear)} · ${words(game.stage)} · Day ${game.day}`}
      actions={<Link to={`/schedule?day=${game.day}`} className="action">Day {game.day} schedule</Link>} />
    <GameScorebug game={game} names={names} />
    {game.status === "FINAL" && game.revealed ? <>
      <BoxScore box={away} /><BoxScore box={home} />
      <Panel title="Injuries">{injuries.length ? <ul className="panel-pad space-y-2">{injuries.map((injury) =>
        <li key={injury.playerSlug}><Link className="underline" to={`/players/${injury.playerSlug}`}>{injury.playerSlug.replaceAll("-", " ")}</Link> · {injury.description} · {injury.gamesOut} games out</li>)}</ul> : <Empty>No injuries were reported for this game.</Empty>}</Panel>
    </> : <div className="panel"><Empty>Box scores appear after the league releases the final result.</Empty></div>}
  </>}</QueryView>;
}
