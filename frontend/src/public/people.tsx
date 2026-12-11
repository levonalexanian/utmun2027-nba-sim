import { useDeferredValue, type CSSProperties } from "react";
import { Link, useParams, useSearchParams } from "react-router";
import { api } from "../api/client";
import type { RosterPlayer, SeasonStats } from "../api/types";
import { apiUrl } from "../api/transport";
import { useQuery } from "../api/use-query";
import { teamColor } from "../teams";
import { decimal, fraction, missing, seasonLabel, words } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { DataTable, Empty, PageTitle, Panel, TeamChip, type TableColumn } from "../ui/ui";
import { CapMeter, PickDescription, PlayerLink, PlayerPortrait, RowList, SalaryPips, ScoreGrid, TeamDetailLabel, TeamSelect, TransactionFeed, groupLabel, perGame, publicPoll } from "./components";
import { useTeams } from "./competition";

export function TeamsPage() {
  const query = useTeams();
  return <>
    <PageTitle title="Teams" detail="32 franchises across six divisions." />
    <QueryView query={query}>{(teams) => <div className="league-columns">
      {["EAST", "WEST"].map((conference) => <section key={conference} className="stack content-start">
        <h2 className="text-[32px]">{groupLabel(conference)}</h2>
        {[...new Set(teams.filter((team) => team.conference === conference).map((team) => team.division))].map((division) =>
          <Panel title={words(division)} key={division}>
            <div className="divide-y divide-line">{teams.filter((team) => team.division === division).map((team) =>
              <Link className="team-directory-row" key={team.abbreviation} to={`/teams/${team.abbreviation}`}
                style={{ "--team-primary": teamColor(team.abbreviation)?.primary } as CSSProperties}>
                <TeamChip abbr={team.abbreviation} /><span className="min-w-0"><strong className="block">{team.name}</strong>
                  <span className="text-xs text-muted">GM {team.gmName}</span></span><span className="ml-auto text-muted" aria-hidden="true">↗</span>
              </Link>)}</div>
          </Panel>)}
      </section>)}
    </div>}</QueryView>
  </>;
}

const rosterColumns: TableColumn<RosterPlayer>[] = [
  { id: "player", label: "Player", pinned: true, cell: (p) => <PlayerLink slug={p.slug} name={p.name} />, sort: (p) => p.name },
  { id: "position", label: "Pos", cell: (p) => p.position },
  { id: "role", label: "Role", cell: (p) => p.isStarter ? "Starter" : "Bench" },
  { id: "cost", label: "Cost", numeric: true, cell: (p) => <SalaryPips cost={p.salaryCost} />, sort: (p) => p.salaryCost },
  { id: "minutes", label: "Min target", numeric: true, cell: (p) => p.targetMinutes ?? missing, sort: (p) => p.targetMinutes },
  { id: "overall", label: "OVR", numeric: true, cell: (p) => p.overall ?? missing, sort: (p) => p.overall },
  { id: "status", label: "Status", cell: (p) => p.injured ? <span className="text-loss">Injured</span> : missing },
];

export function TeamPage() {
  const params = useParams();
  const abbr = (params.abbr ?? "").toUpperCase();
  const query = useQuery(apiUrl(`/teams/${encodeURIComponent(abbr)}`), (signal) => api.team(abbr, signal), publicPoll);
  return <QueryView query={query}>{({ team, standing, cap, roster, picks, tactics, staff, recentGames, transactions }) => <>
    <header className="flex flex-wrap items-center gap-4 border-l-3 pl-4" style={{ borderColor: teamColor(team.abbreviation)?.primary }}>
      <TeamChip abbr={team.abbreviation} size={40} />
      <div className="grid gap-2">
        <p className="eyebrow">{groupLabel(team.conference)} · {words(team.division)}</p>
        <h1 className="text-[40px] sm:text-[48px]">{team.name}</h1>
        <TeamDetailLabel seed={standing.seed} wins={standing.wins} losses={standing.losses} gmName={team.gmName} />
      </div>
    </header>
    <div className="team-detail-layout" style={{ "--team-primary": teamColor(team.abbreviation)?.primary } as CSSProperties}>
      <Panel title="Salary cap" className="team-cap"><div className="panel-pad"><CapMeter cap={cap} abbr={team.abbreviation} /></div></Panel>
      <div className="stack team-games content-start">
        <Panel title="Roster" className="team-roster" actions={<span className="eyebrow">{roster.length} players</span>}>
          {roster.length ? <DataTable caption={`${team.name} roster`} columns={rosterColumns} rows={roster} rowKey={(player) => player.slug} /> :
            <Empty>{team.isExpansion ? "The roster fills through the expansion draft and later signings." : "Players appear once the opening roster is loaded."}</Empty>}
        </Panel>
        <Panel title="Recent games"><div className="p-3"><ScoreGrid games={recentGames} empty="Results appear after the team plays its first game." /></div></Panel>
        <Panel title="Team transactions"><TransactionFeed entries={transactions} /></Panel>
      </div>
      <div className="stack team-details content-start">
        <Panel title="Draft picks">{picks.length ? <RowList>{picks.map((pick) => <li key={pick.id}><PickDescription pick={pick} /></li>)}</RowList> : <Empty>Draft assets appear when assigned to this team.</Empty>}</Panel>
        <Panel title="Tactics &amp; staff">
          {tactics && <dl className="panel-pad grid grid-cols-[1fr_auto] gap-2 text-[13px]">
            <dt>Pace</dt><dd>{tactics.pace}</dd><dt>3-point emphasis</dt><dd>{tactics.threePointEmphasis}</dd>
            <dt>Defensive focus</dt><dd>{words(tactics.defensiveFocus)}</dd><dt>Load management</dt><dd>{tactics.loadManagement}</dd>
            <dt>Development plan</dt><dd>{words(tactics.developmentPlan)}</dd>
          </dl>}
          {tactics?.notes && <p className="px-4 pb-4 text-muted">{tactics.notes}</p>}
          {staff.length > 0 && <RowList>{staff.map((member) => <li className="border-t border-line" key={member.role}>
            <span className="eyebrow">{words(member.role)}</span><p>{member.name ?? "Vacant"}</p>
            <span className="text-xs text-muted">Quality {member.quality}/10{member.plan && ` · ${member.plan}`}</span>
          </li>)}</RowList>}
          {!tactics && !staff.length && <Empty>Staff and tactics appear once the League Office assigns them.</Empty>}
        </Panel>
      </div>
    </div>
  </>}</QueryView>;
}

export function PlayersPage() {
  const [params, setParams] = useSearchParams();
  const q = params.get("q") ?? "";
  const team = params.get("team") ?? "";
  const position = params.get("position") ?? "";
  const pool = params.get("pool") ?? "";
  const offset = Math.max(0, Number(params.get("offset")) || 0);
  const deferred = useDeferredValue(q);
  const { names } = useTeams();
  const filters = { q: deferred, team, position, pool, offset, limit: 24 };
  const query = useQuery(apiUrl("/players", filters), (signal) => api.players(filters, signal));
  function change(key: string, value: string | number) {
    const next = new URLSearchParams(params);
    if (key !== "offset") next.delete("offset");
    if (value) next.set(key, String(value)); else next.delete(key);
    setParams(next, { replace: key === "q" });
  }
  return <>
    <PageTitle title="Players" detail="Find rostered players, free agents and draft prospects." />
    <div className="panel panel-pad player-filters">
      <label className="form-label">Search<input className="field" type="search" value={q} onChange={(event) => change("q", event.target.value)} placeholder="Player name" /></label>
      <TeamSelect names={names} value={team} onChange={(value) => change("team", value)} />
      <label className="form-label">Position<select className="field" value={position} onChange={(event) => change("position", event.target.value)}>
        <option value="">All positions</option>{["PG", "SG", "SF", "PF", "C"].map((value) => <option key={value}>{value}</option>)}
      </select></label>
      <label className="form-label">Player pool<select className="field" value={pool} onChange={(event) => change("pool", event.target.value)}>
        <option value="">All players</option><option value="ROSTER">Rostered</option><option value="FREE_AGENT">Free agents</option><option value="PROSPECT">Prospects</option>
      </select></label>
    </div>
    <QueryView query={query}>{({ players, nextOffset }) => <>
      {players.length ? <div className="player-grid">{players.map((player) =>
        <Link className="portrait-link" key={player.slug} to={`/players/${player.slug}`} aria-label={player.name}><PlayerPortrait player={player} /></Link>)}</div> :
        <div className="panel"><Empty>No players match these filters.</Empty></div>}
      {(offset > 0 || nextOffset !== null) && <div className="cluster">
        <button className="action" type="button" disabled={!offset} onClick={() => change("offset", Math.max(0, offset - 24))}>Previous players</button>
        <span className="text-muted text-sm">{offset + 1}–{offset + players.length}</span>
        <button className="action" type="button" disabled={nextOffset === null} onClick={() => change("offset", nextOffset ?? 0)}>Next players</button>
      </div>}
    </>}</QueryView>
  </>;
}

type SeasonRow = SeasonStats & { simulated: boolean; teamCode: string };
const seasonColumns: TableColumn<SeasonRow>[] = [
  { id: "year", label: "Season", pinned: true, cell: (stats) => <span className={stats.simulated ? "text-accent font-semibold" : ""}>
    {seasonLabel(stats.seasonYear)} {stats.simulated && <span className="badge current">SIM</span>}</span> },
  { id: "team", label: "Team", cell: (stats) => stats.teamCode },
  { id: "gp", label: "GP", numeric: true, cell: (stats) => stats.games },
  ...([["MPG", "minutes"], ["PPG", "points"], ["RPG", "rebounds"], ["APG", "assists"], ["SPG", "steals"], ["BPG", "blocks"]] as [string, keyof SeasonStats][]).map(([label, key]) => ({ id: key, label, numeric: true, cell: (stats: SeasonRow) => perGame(stats, key) })),
  { id: "fg", label: "FG%", numeric: true, cell: (stats) => fraction(stats.fieldGoalsAttempted ? stats.fieldGoalsMade / stats.fieldGoalsAttempted : null) },
];

export function PlayerPage() {
  const { slug = "" } = useParams();
  const query = useQuery(apiUrl(`/players/${encodeURIComponent(slug)}`), (signal) => api.player(slug, signal), publicPoll);
  return <QueryView query={query}>{({ player, bio, contract, ratings, historicalStats, seasonStats, currentSeasonStats, gameLog }) => {
    const simulated = currentSeasonStats && !seasonStats.some((row) => row.seasonYear === currentSeasonStats.seasonYear) ? [currentSeasonStats, ...seasonStats] : seasonStats;
    const rows: SeasonRow[] = [
      ...simulated.map((row) => ({ ...row, simulated: true, teamCode: player.team ?? missing })),
      ...historicalStats.map((row) => ({ ...row, simulated: false })),
    ].sort((a, b) => b.seasonYear - a.seasonYear);
    return <>
      <PageTitle title={player.name} detail={`Player profile · ${player.position}`} actions={
        player.team ? <Link className="action" to={`/teams/${player.team}`}>View {player.team} roster</Link> : undefined} />
      <div className="player-profile-layout">
        <div className="stack content-start">
          <PlayerPortrait player={player} bio={bio} stats={(currentSeasonStats?.games ? currentSeasonStats : historicalStats[0]) ?? null} className="player-portrait-xl" />
          <Panel title="Player file"><dl className="panel-pad grid grid-cols-[1fr_auto] gap-2 text-[13px]">
            <dt>Experience</dt><dd>{bio.yearsPro} seasons</dd>
            <dt>Country</dt><dd>{bio.country ?? missing}</dd>
            <dt>College</dt><dd>{bio.college ?? bio.previousTeam ?? missing}</dd>
            <dt>Draft</dt><dd>{bio.draftYear ?? missing}{bio.draftPickNumber && ` · #${bio.draftPickNumber}`}</dd>
            <dt>Salary cost</dt><dd>{contract?.salaryCost ?? player.salaryCost}</dd>
            <dt>Overall rating</dt><dd>{ratings?.overall ?? missing}</dd>
          </dl></Panel>
        </div>
        <div className="stack content-start">
          <Panel title="Season history">{rows.length ? <DataTable caption="Season statistics" columns={seasonColumns} rows={rows} rowKey={(row) => `${row.simulated}:${row.seasonYear}:${row.teamCode}`} /> :
            <Empty>{bio.noHistoryReason ?? "Season statistics appear after the player logs minutes."}</Empty>}</Panel>
          <Panel title="Simulation game log">{gameLog.length ? <DataTable caption="Simulation game log" rows={gameLog} rowKey={({ game }) => game.id} columns={[
            { id: "game", label: "Game", pinned: true, cell: ({ game }) => <Link to={`/games/${game.id}`}>Day {game.day} · {game.awayTeam} at {game.homeTeam}</Link> },
            { id: "minutes", label: "MIN", numeric: true, cell: ({ line }) => line.dnpReason ? "DNP" : decimal(line.minutes) },
            { id: "points", label: "PTS", numeric: true, cell: ({ line }) => line.dnpReason ? missing : line.points },
            { id: "rebounds", label: "REB", numeric: true, cell: ({ line }) => line.dnpReason ? missing : line.rebounds },
            { id: "assists", label: "AST", numeric: true, cell: ({ line }) => line.dnpReason ? missing : line.assists },
          ]} /> : <Empty>Game logs appear after the player is included in a revealed box score.</Empty>}</Panel>
        </div>
      </div>
    </>;
  }}</QueryView>;
}
