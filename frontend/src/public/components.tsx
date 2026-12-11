import type { CSSProperties, ReactNode } from "react";
import { Link } from "react-router";
import type { Bio, Cap, Game, PlayerCard as Player, SeasonStats, Standing, Transaction } from "../api/types";
import { teamColor } from "../teams";
import { decimal, fraction, missing, seasonLabel, words } from "../ui/format";
import { DataTable, Empty, TeamChip, type TableColumn } from "../ui/ui";

export const publicPoll = 15_000;

export function PlayerLink({ slug, name, className }: { slug: string; name?: string | null; className?: string }) {
  return <Link to={`/players/${encodeURIComponent(slug)}`} className={className}>{name ?? "Player profile"}</Link>;
}

export function TeamLink({ abbr, name }: { abbr: string; name?: string }) {
  return <Link className="team-link" to={`/teams/${abbr}`} aria-label={name ? undefined : abbr}>
    <TeamChip abbr={abbr} size={20} />{name && <span>{name}</span>}
  </Link>;
}

export function record(standing?: Standing) {
  return standing ? `${standing.wins}–${standing.losses}` : missing;
}

export function StandingTable({ caption, rows, names, compact = false, divide = true }: {
  caption: string; rows: Standing[]; names: Record<string, string>; compact?: boolean; divide?: boolean;
}) {
  const columns: TableColumn<Standing>[] = [
    { id: "seed", label: "Seed", numeric: true, cell: (row) => <span title={divide && row.seed <= 6 ? "Playoffs" : divide && row.seed <= 10 ? "Play-in" : undefined}>{row.seed}</span> },
    { id: "team", label: "Team", pinned: true, cell: (row) => <TeamLink abbr={row.team} name={names[row.team]} /> },
    { id: "w", label: "W", numeric: true, cell: ({ wins, seed }) => <span className={seed === 1 ? "font-semibold" : ""}>{wins}</span> },
    { id: "l", label: "L", numeric: true, cell: ({ losses }) => losses },
    { id: "pct", label: "Pct", numeric: true, cell: ({ winPct }) => fraction(winPct) },
    { id: "gb", label: "GB", numeric: true, cell: ({ gamesBack }) => gamesBack === 0 ? missing : decimal(gamesBack) },
  ];
  if (!compact) columns.push(
    { id: "streak", label: "Strk", cell: ({ streak }) => <span title={streak?.startsWith("W") ? "Win streak" : "Loss streak"} className={streak?.startsWith("W") ? "text-win" : streak ? "text-loss" : ""}>{streak ?? missing}</span> },
    { id: "home", label: "Home", numeric: true, cell: (row) => `${row.homeWins}–${row.homeLosses}` },
    { id: "away", label: "Away", numeric: true, cell: (row) => `${row.awayWins}–${row.awayLosses}` },
    { id: "last10", label: "L10", numeric: true, cell: (row) => `${row.lastTenWins}–${row.lastTenLosses}` },
  );
  return rows.length ? <>
    <div className="standings-table-shell"><DataTable rows={rows} columns={columns} caption={caption} rowKey={(row) => row.team}
      rowClass={({ seed }) => divide ? seed === 6 ? "seed-cut" : seed === 10 ? "play-in-cut" : undefined : undefined} /></div>
    {divide && !compact && <div className="flex gap-4 border-t border-line px-4 py-2 text-xs text-muted">
      <span className="flex items-center gap-2"><i className="w-4 border-t border-rule" />Playoffs 1–6</span>
      <span className="flex items-center gap-2"><i className="w-4 border-t border-dashed border-rule" />Play-in 7–10</span>
    </div>}
  </> : <Empty>Standings appear when the season is initialized.</Empty>;
}

export function ScoreRows({ game, records, large = false }: { game: Game; records?: Record<string, Standing>; large?: boolean }) {
  const final = game.status === "FINAL" && game.revealed && game.homeScore != null && game.awayScore != null;
  const rows = [[game.awayTeam, game.awayScore, game.homeScore], [game.homeTeam, game.homeScore, game.awayScore]] as const;
  return <div className={`score-rows ${large ? "score-rows-large" : ""}`}>
    {rows.map(([team, score, other], index) => {
      const won = final && score! > other!;
      return <div key={team} className="score-row">
        <TeamChip abbr={team} size={large ? 40 : 28} />
        <span className="text-muted score-side">{records?.[team] ? record(records[team]) : index === 0 ? "Away" : "Home"}</span>
        {final && <span className={`score ${won ? "text-text" : "text-muted"}`}>{score}</span>}
      </div>;
    })}
  </div>;
}

export function ScoreTile({ game, records }: { game: Game; records?: Record<string, Standing> }) {
  const final = game.status === "FINAL" && game.revealed;
  const label = final ? `${game.awayTeam} ${game.awayScore}, ${game.homeTeam} ${game.homeScore}. Final` : `${game.awayTeam} at ${game.homeTeam}. Scheduled`;
  return <Link to={`/games/${game.id}`} className="panel score-tile" aria-label={label}>
    <div className="score-tile-head">
      <span className="eyebrow">{final ? game.overtimePeriods ? `Final · ${game.overtimePeriods > 1 ? game.overtimePeriods : ""}OT` : "Final" : "Scheduled"}</span>
      <span className="text-muted" aria-hidden="true">↗</span>
    </div>
    <ScoreRows game={game} records={records} />
  </Link>;
}

export function ScoreGrid({ games, records, empty = "No games are scheduled for this day." }: { games: Game[]; records?: Record<string, Standing>; empty?: string }) {
  return games.length ? <div className="score-grid">{games.map((game) => <ScoreTile key={game.id} game={game} records={records} />)}</div> : <div className="panel"><Empty>{empty}</Empty></div>;
}

const tags: Record<string, string> = {
  TRADE_APPROVED: "Trade", TRADE_REVERTED: "Trade", FREE_AGENT_SIGNED: "Sign", FREE_AGENT_LISTED: "Free agency",
  PLAYER_RELEASED: "Release", DRAFT_SELECTION: "Draft", DRAFT_PICK_RESOLVED: "Draft", DRAFT_LOTTERY: "Draft",
  EXPANSION_SELECTION: "Expansion", INJURY_EDIT: "Injury",
};

export function TransactionFeed({ entries }: { entries: Transaction[] }) {
  return entries.length ? <ul className="divide-y divide-line">
    {entries.map((entry) => <li key={entry.id} className="transaction-row">
      <span className="badge uppercase">{tags[entry.kind] ?? "League"}</span>
      <div className="flex flex-wrap gap-1">{entry.teams.map((abbr) => <TeamLink key={abbr} abbr={abbr} />)}</div>
      <span>{entry.summary}</span>
      <span className="text-xs whitespace-nowrap text-muted">Day {entry.simDay}</span>
    </li>)}
  </ul> : <Empty>League activity appears here as transactions are announced.</Empty>;
}

export function CapMeter({ cap, abbr }: { cap: Cap; abbr: string }) {
  const max = Math.max(cap.used, cap.limit, 1);
  const segments = Math.min(max, 80);
  return <div className="grid gap-2" style={{ "--team-primary": teamColor(abbr)?.primary } as CSSProperties}>
    <div className="flex flex-wrap justify-between gap-2">
      <span><b>{cap.used} / {cap.limit}</b> <span className={cap.room < 0 ? "text-loss" : "text-muted"}>· {cap.room < 0 ? `${-cap.room} over` : `${cap.room} room`}</span></span>
      <span className="text-muted">Roster <b className="text-text">{cap.rosterCount}/{cap.rosterMax}</b></span>
    </div>
    <div className="cap-segments" style={{ gridTemplateColumns: `repeat(${segments}, minmax(0, 1fr))` }} aria-hidden="true">
      {Array.from({ length: segments }, (_, index) => {
        const unit = (index + 1) * max / segments;
        return <span key={index} className={unit > cap.limit ? "bg-loss" : unit <= cap.used ? "cap-used" : "bg-raised"} />;
      })}
      <span className="cap-marker" style={{ left: `${100 * cap.limit / max}%` }} />
    </div>
  </div>;
}

export function SalaryPips({ cost }: { cost: number }) {
  return <span className="salary-pips" aria-label={`Salary cost ${cost}`}>
    {Array.from({ length: Math.max(4, cost) }, (_, index) => <i key={index} className={index < cost ? "bg-text" : "bg-rule"} aria-hidden="true" />)}
  </span>;
}

export function PlayerPortrait({ player, bio, stats, className = "" }: { player: Player; bio?: Bio; stats?: SeasonStats | null; className?: string }) {
  const height = bio?.heightInches;
  const since = Date.parse(bio?.birthDate ?? "");
  const age = Number.isFinite(since) && stats ? Math.floor((Date.UTC(stats.seasonYear, 9, 1) - since) / (365.25 * 86400000)) : null;
  const bioLine = [age !== null ? `Age ${age}` : null, height ? `${Math.floor(height / 12)}′ ${height % 12}″` : null, bio?.weightLbs ? `${bio.weightLbs} lb` : null].filter(Boolean).join(" · ");
  const metrics: [string, string][] = [
    ["PTS", perGame(stats, "points")], ["REB", perGame(stats, "rebounds")], ["AST", perGame(stats, "assists")],
    ["STL", perGame(stats, "steals")], ["BLK", perGame(stats, "blocks")],
    ["FG%", stats?.fieldGoalsAttempted ? fraction(stats.fieldGoalsMade / stats.fieldGoalsAttempted) : missing],
  ];
  const status = player.injured ? "Injured" : player.freeAgent ? "Free agent" : player.prospect ? "Prospect" :
    bio?.yearsPro === 0 ? "Rookie" : "Active";
  const color = teamColor(player.team);
  return <article className={`panel player-portrait ${className}`} style={{ "--team-primary": color?.primary, "--team-on": color?.onPrimary } as CSSProperties}>
    <div className="player-portrait-band">
      <TeamChip abbr={player.team ?? (player.freeAgent ? "FA" : undefined)} />
      <span className="eyebrow">{player.position}</span>
    </div>
    <div className="player-portrait-body">
      <p className="player-number display">{player.jerseyNumber ?? missing}</p>
      <p className="display player-name">{player.name}</p>
      {bioLine && <p className="text-[12px] text-muted">{bioLine}</p>}
      <div className="mt-2 flex flex-wrap items-center justify-between gap-1">
        <SalaryPips cost={player.salaryCost} />
        <span className={`badge ${player.injured ? "text-loss" : ""}`}>{status}</span>
      </div>
      {stats !== undefined && <dl className="mt-3 grid grid-cols-3 gap-2 border-t border-line pt-2">
        {metrics.map(([label, value]) => <div key={label}><dt className="eyebrow">{label}</dt><dd className="font-semibold">{value}</dd></div>)}
      </dl>}
    </div>
  </article>;
}

export function perGame(stats: SeasonStats | null | undefined, key: keyof SeasonStats) {
  return stats?.games ? decimal(stats[key] / stats.games) : missing;
}

export function TeamDetailLabel({ year, seed, wins, losses, gmName }: { year?: number; seed: number; wins: number; losses: number; gmName: string }) {
  return <div className="flex flex-wrap gap-x-3 gap-y-1 text-muted">
    {year && <span>{seasonLabel(year)}</span>}<span>{wins}–{losses}</span><span>Seed {seed}</span><span>GM {gmName}</span>
  </div>;
}

export function TeamSelect({ names, value, onChange, label = "Team", all = "All teams" }: {
  names: Record<string, string>; value: string; onChange: (value: string) => void; label?: string; all?: string;
}) {
  return <label className="form-label">
    <span>{label}</span>
    <select className="field" value={value} onChange={(event) => onChange(event.target.value)}>
      <option value="">{all}</option>
      {Object.entries(names).sort((a, b) => a[1].localeCompare(b[1])).map(([abbr, name]) => <option key={abbr} value={abbr}>{abbr} · {name}</option>)}
    </select>
  </label>;
}

export function PickDescription({ pick }: { pick: { year: number; round: number; originalTeam: string; pickNumber: number | null; protectionNotes: string | null; resolutionNotes: string | null } }) {
  return <div><strong>{pick.year} · Round {pick.round}</strong> <span className="text-muted">via {pick.originalTeam}{pick.pickNumber ? ` · Pick ${pick.pickNumber}` : ""}</span>
    {pick.protectionNotes && <p className="text-muted">{pick.protectionNotes}</p>}
    {pick.resolutionNotes && <p className="text-muted">{pick.resolutionNotes}</p>}
  </div>;
}

export function RowList({ children }: { children: ReactNode }) {
  return <ul className="divide-y divide-line [&>li]:px-4 [&>li]:py-3">{children}</ul>;
}

export function groupLabel(conference: string, division?: string) {
  return division ? `${words(division)} division` : conference === "EAST" ? "Eastern Conference" : "Western Conference";
}
