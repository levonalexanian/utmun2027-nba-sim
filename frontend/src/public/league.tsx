import { Link, useSearchParams } from "react-router";
import { api } from "../api/client";
import type { LeaderStat, Leaders, Popularity } from "../api/types";
import { apiUrl } from "../api/transport";
import { useQuery } from "../api/use-query";
import { fraction, missing, seasonLabel, signed, words } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { useLeagueStatus } from "../ui/status";
import { Empty, PageTitle, Panel, TeamChip } from "../ui/ui";
import { ScoreGrid, StandingTable, TeamLink, TeamSelect, TransactionFeed, groupLabel, publicPoll } from "./components";
import { useTeams } from "./competition";

export const metrics: Record<LeaderStat, string> = {
  PTS: "Points", REB: "Rebounds", AST: "Assists", STL: "Steals", BLK: "Blocks",
  TOV: "Turnovers", MIN: "Minutes", FG_PCT: "Field goal %", THREE_PCT: "3-point %", FT_PCT: "Free throw %",
};

export function LeaderList({ data, compact = false }: { data: Leaders; compact?: boolean }) {
  const maximum = Math.max(...data.leaders.map(({ value }) => value), .01);
  return data.leaders.length ? <ol className={`leader-list ${compact ? "leader-list-compact" : ""}`}>
    {data.leaders.map(({ rank, player, games, value }) => <li key={player.slug}>
      <span className="leader-rank">{rank}</span>
      <Link className="leader-name" to={`/players/${player.slug}`}><TeamChip abbr={player.team} size={20} /><span>{player.name}</span></Link>
      {!compact && <span className="leader-games text-muted">{games} GP</span>}
      <div className="leader-value">
        <span aria-hidden="true" style={{ width: `${Math.max(0, 100 * value / maximum)}%` }} />
        <strong className="score">{data.stat.endsWith("PCT") ? fraction(value) : value.toFixed(1)}</strong>
      </div>
    </li>)}
  </ol> : <Empty>Leaders appear when players reach the qualification minimum.</Empty>;
}

export function LeadersPage() {
  const [params, setParams] = useSearchParams();
  const key = params.get("stat") ?? "PTS";
  const stat = (Object.hasOwn(metrics, key) ? key : "PTS") as LeaderStat;
  const query = useQuery(apiUrl("/leaders", { stat, limit: 20 }), (signal) => api.leaders({ stat, limit: 20 }, signal), publicPoll);
  return <>
    <PageTitle title="League leaders" detail={query.data ? `Top 20 · Minimum ${query.data.minGames} games` : "Top 20 qualified players by statistic."} />
    <div className="cluster" role="group" aria-label="Leaderboard statistic">
      {Object.entries(metrics).map(([metric, name]) => <button type="button" className="action" aria-pressed={metric === stat} key={metric} onClick={() => setParams({ stat: metric })}>{name}</button>)}
    </div>
    <QueryView query={query}>{(data) => <Panel title={metrics[stat]}><LeaderList data={data} /></Panel>}</QueryView>
  </>;
}

function chronological(history: Popularity["history"]) {
  return [...history].sort((a, b) => a.createdAt.localeCompare(b.createdAt) || a.id - b.id);
}

export function PopularityMeter({ data }: { data: Popularity }) {
  const latest = chronological(data.history).at(-1);
  const delta = latest ? latest.newValue - latest.previousValue : 0;
  return <div className="popularity-meter">
    <div className="popularity-value"><span className="display">{data.value}</span><span className="text-muted">/ 100</span>
      {latest && <span className={`badge ${delta > 0 ? "text-win" : delta < 0 ? "text-loss" : ""}`}>{signed(delta)}</span>}
    </div>
    <div className="popularity-track" role="meter" aria-label="League popularity" aria-valuenow={data.value} aria-valuemin={0} aria-valuemax={100}
      aria-valuetext={latest ? `${data.value} out of 100, previous ${latest.previousValue}` : `${data.value} out of 100`}>
      <span style={{ width: `${data.value}%` }} />
      {latest && <i style={{ left: `${Math.max(0, Math.min(100, latest.previousValue))}%` }} />}
    </div>
    <p>{latest?.reason ?? "The League Office has yet to record a popularity change."}</p>
  </div>;
}

export function PopularityChart({ data }: { data: Popularity }) {
  const history = chronological(data.history);
  const values = history.length ? [history[0]!.previousValue, ...history.map((point) => point.newValue)] : [];
  if (!values.length) return <Empty>History appears after the first popularity adjustment.</Empty>;
  const points = values.map((value, index) => [38 + index * 545 / (values.length - 1), 16 + (100 - value) * 1.6] as const);
  return <svg className="popularity-chart" viewBox="0 0 600 200" role="img" aria-label={`Popularity moved from ${values[0]} to ${values.at(-1)} across ${history.length} updates.`}>
    {[0, 25, 50, 75, 100].map((value) => {
      const y = 16 + (100 - value) * 1.6;
      return <g key={value}><text x="28" y={y + 4} textAnchor="end">{value}</text><path d={`M38 ${y}H583`} /></g>;
    })}
    <polyline points={points.map((point) => point.join(",")).join(" ")} fill="none" vectorEffect="non-scaling-stroke" />
    {points.map(([x, y], index) => <circle key={index} cx={x} cy={y} r={3} />)}
  </svg>;
}

export function PopularityPage() {
  const query = useQuery("/api/popularity", api.popularity, publicPoll);
  return <>
    <PageTitle title="League popularity" detail="The League Office records a reason for every change." />
    <QueryView query={query}>{(data) => <>
      <div className="league-columns">
        <Panel title="Current reading"><div className="panel-pad"><PopularityMeter data={data} /></div></Panel>
        <Panel title="Popularity history"><div className="panel-pad"><PopularityChart data={data} /></div></Panel>
      </div>
      <Panel title="Logged changes">
        {data.history.length ? <ol className="divide-y divide-line">{chronological(data.history).reverse().map((entry) =>
          <li key={entry.id} className="panel-pad flex items-start gap-3">
            <span className={`badge ${entry.newValue >= entry.previousValue ? "text-win" : "text-loss"}`}>{signed(entry.newValue - entry.previousValue)}</span>
            <div><strong>{entry.reason}</strong><p className="text-muted text-sm">{entry.previousValue} → {entry.newValue} · <time dateTime={entry.createdAt}>{new Date(entry.createdAt).toLocaleDateString()}</time></p></div>
          </li>)}</ol> : <Empty>No popularity changes have been recorded.</Empty>}
      </Panel>
    </>}</QueryView>
  </>;
}

const kinds = [
  ["TRADE_APPROVED", "Trades"], ["TRADE_REVERTED", "Trade reversals"], ["FREE_AGENT_SIGNED", "Signings"],
  ["FREE_AGENT_LISTED", "Free agent listings"], ["DRAFT_SELECTION", "Draft selections"], ["EXPANSION_SELECTION", "Expansion picks"],
  ["INJURY_EDIT", "Injuries"], ["POPULARITY_EDIT", "Popularity"], ["SETTINGS_EDIT", "League settings"],
];

export function TransactionsPage() {
  const [params, setParams] = useSearchParams();
  const team = params.get("team") ?? "";
  const kind = params.get("kind") ?? "";
  const offset = Math.max(0, Number(params.get("offset")) || 0);
  const { names } = useTeams();
  const query = useQuery(apiUrl("/transactions", { team, kind, offset, limit: 30 }), (signal) => api.transactions({ team, kind, offset, limit: 30 }, signal), publicPoll);
  function change(key: string, value: string | number) {
    const next = new URLSearchParams(params);
    if (key !== "offset") next.delete("offset");
    if (value) next.set(key, String(value)); else next.delete(key);
    setParams(next);
  }
  return <>
    <PageTitle title="Transactions" detail="Official league activity and roster moves." />
    <div className="panel panel-pad flex flex-wrap items-end gap-3">
      <TeamSelect names={names} value={team} onChange={(value) => change("team", value)} />
      <label className="form-label">Transaction type<select className="field" value={kind} onChange={(event) => change("kind", event.target.value)}>
        <option value="">All types</option>{kinds.map(([key, label]) => <option key={key} value={key}>{label}</option>)}
      </select></label>
    </div>
    <QueryView query={query}>{({ transactions, nextOffset }) => <Panel title="League activity">
      <TransactionFeed entries={transactions} />
      {(offset > 0 || nextOffset !== null) && <div className="panel-pad cluster">
        <button className="action" type="button" disabled={!offset} onClick={() => change("offset", Math.max(0, offset - 30))}>Previous</button>
        <button className="action" type="button" disabled={nextOffset === null} onClick={() => change("offset", nextOffset ?? 0)}>Next</button>
      </div>}
    </Panel>}</QueryView>
  </>;
}

export function FreeAgentsPage() {
  const query = useQuery("/api/free-agents", api.freeAgents, publicPoll);
  return <>
    <PageTitle title="Free agents" detail="Available players, team eligibility and announced signings." />
    <QueryView query={query}>{({ freeAgents }) => ["AVAILABLE", "SIGNED"].map((status) => {
      const entries = freeAgents.filter((entry) => entry.status === status);
      return <Panel key={status} title={status === "AVAILABLE" ? "Available pool" : "Signed results"}>
        {entries.length ? <ul className="divide-y divide-line">{entries.map((entry) =>
          <li key={entry.id} className="panel-pad flex flex-wrap items-center gap-3">
            <Link className="min-h-11 inline-flex items-center font-semibold hover:underline" to={`/players/${entry.player.slug}`}>{entry.player.name}</Link>
            <span className="badge">{entry.player.position}</span>
            <span className="text-muted">Salary cost {entry.salaryCost ?? entry.player.salaryCost ?? missing}</span>
            {entry.signedTeam ? <TeamLink abbr={entry.signedTeam} /> : entry.allowedTeams.length ?
              <div className="cluster"><span className="text-muted">Eligible</span>{entry.allowedTeams.map((abbr) => <TeamLink key={abbr} abbr={abbr} />)}</div> :
              <span className="text-muted">Unrestricted</span>}
            {entry.notes && status === "AVAILABLE" && <span className="basis-full text-muted">{entry.notes}</span>}
          </li>)}</ul> : <Empty>{status === "AVAILABLE" ? "The available pool fills when free agency opens." : "Signings appear here when the League Office awards a contract."}</Empty>}
      </Panel>;
    })}</QueryView>
  </>;
}

function MiniLeaders({ stat }: { stat: LeaderStat }) {
  const query = useQuery(apiUrl("/leaders", { stat, limit: 5 }), (signal) => api.leaders({ stat, limit: 5 }, signal), publicPoll);
  return <Panel title={metrics[stat]}><QueryView query={query}>{(data) => <LeaderList data={data} compact />}</QueryView></Panel>;
}

export function HomePage() {
  const { status } = useLeagueStatus();
  const { names } = useTeams();
  const standings = useQuery("/api/standings", api.standings, publicPoll);
  const results = useQuery(apiUrl("/schedule", { limit: 12 }), (signal) => api.schedule({ limit: 12 }, signal), publicPoll);
  const transactions = useQuery(apiUrl("/transactions", { limit: 10 }), (signal) => api.transactions({ limit: 10 }, signal), publicPoll);
  const popularity = useQuery("/api/popularity", api.popularity, publicPoll);
  const records = Object.fromEntries(standings.data?.conferences.flatMap(({ teams }) => teams.map((row) => [row.team, row])) ?? []);
  return <>
    <header className="home-header panel">
      <div className="home-title">
        <p className="eyebrow">UTMUN 2027 · The NBA</p>
        <h1>The League</h1>
        <p>{status ? `${seasonLabel(status.seasonYear)} · ${words(status.phase)}` : "Committee basketball simulation"}</p>
      </div>
      <div className="home-popularity">
        <Link to="/popularity" className="home-section-link"><h2 className="text-[24px]">League popularity</h2><span aria-hidden="true">↗</span></Link>
        <QueryView query={popularity} rows={2}>{(data) => <PopularityMeter data={data} />}</QueryView>
      </div>
    </header>
    <section className="grid gap-3">
      <div className="home-section-link">
        <div className="cluster"><h2 className="text-[32px]">Latest results</h2>{results.data?.day != null && <span className="badge">Day {results.data.day}</span>}</div>
        <Link className="action" to="/schedule">Full schedule <span aria-hidden="true">↗</span></Link>
      </div>
      <QueryView query={results}>{({ games }) => <ScoreGrid games={games.filter((game) => game.revealed && game.status === "FINAL").slice(0, 6)} records={records}
        empty="Final scores appear after the first games are released." />}</QueryView>
    </section>
    <section className="grid gap-3">
      <div className="home-section-link"><h2 className="text-[32px]">Standings</h2><Link className="action" to="/standings">Full standings <span aria-hidden="true">↗</span></Link></div>
      <QueryView query={standings} rows={6}>{({ conferences }) => <div className="league-columns">
        {conferences.map(({ conference, teams }) => <Panel key={conference} title={groupLabel(conference)} actions={<span className="eyebrow">Top six</span>}>
          <StandingTable caption={groupLabel(conference)} rows={teams.slice(0, 6)} names={names} compact />
        </Panel>)}
      </div>}</QueryView>
    </section>
    <section className="grid gap-3"><div className="home-section-link">
      <h2 className="text-[32px]">Stat leaders</h2><Link className="action" to="/leaders">All leaders <span aria-hidden="true">↗</span></Link>
    </div><div className="home-leaders">
      <MiniLeaders stat="PTS" /><MiniLeaders stat="REB" /><MiniLeaders stat="AST" />
    </div></section>
    <Panel title="Latest transactions" actions={<Link className="action" to="/transactions">All transactions <span aria-hidden="true">↗</span></Link>}>
      <QueryView query={transactions}>{({ transactions }) => <TransactionFeed entries={transactions} />}</QueryView>
    </Panel>
  </>;
}
