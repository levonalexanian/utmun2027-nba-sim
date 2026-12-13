import {
  useEffect,
  useRef,
  useState,
  type CSSProperties,
  type ReactNode,
} from "react";
import { Link } from "react-router";
import type {
  AuditKind,
  Bio,
  Cap,
  Game,
  PlayerCard as Player,
  SeasonStats,
  Standing,
  Transaction,
} from "../api/types";
import { teamColor } from "../teams";
import { decimal, fraction, missing, seasonLabel } from "../ui/format";
import { DataTable, Empty, TeamChip, type TableColumn } from "../ui/ui";

export { PickDescription } from "./pick-description";
export { publicPoll } from "../ui/polling";

export function PlayerLink({
  slug,
  name,
  className,
  children,
  summary,
}: {
  slug: string;
  name?: string | null | undefined;
  className?: string;
  children?: ReactNode;
  summary?: string;
}) {
  return (
    <Link
      to={`/players/${encodeURIComponent(slug)}`}
      className={className}
      aria-label={
        summary
          ? `Player profile · ${summary}`
          : children
            ? (name ?? undefined)
            : undefined
      }
    >
      {children ?? name ?? "Player profile"}
    </Link>
  );
}

export function TeamLink({
  abbr,
  name,
}: {
  abbr: string;
  name?: string | undefined;
}) {
  return (
    <Link
      className="team-link"
      to={`/teams/${abbr}`}
      aria-label={name ? `${abbr} ${name}` : abbr}
    >
      <TeamChip abbr={abbr} size={20} />
      {name && <span>{name}</span>}
    </Link>
  );
}

export function GamesBack({ value }: { value: number }) {
  return value === 0 ? missing : decimal(value);
}

export function Streak({ value }: { value: string | null }) {
  if (!value) return missing;
  const won = value.startsWith("W");
  return (
    <span
      title={won ? "Win streak" : "Loss streak"}
      className={won ? "text-win" : "text-loss"}
    >
      {value}
    </span>
  );
}

const conferenceCutoffs = [
  { seed: 6, className: "seed-cut", label: "Playoffs 1–6" },
  { seed: 10, className: "play-in-cut", label: "Play-in 7–10" },
];

export function cutoffClass({ seed }: Standing) {
  return conferenceCutoffs.find((cutoff) => cutoff.seed === seed)?.className;
}

export function CutoffLegend() {
  return (
    <div className="cutoff-legend">
      {conferenceCutoffs.map(({ className, label }) => (
        <span key={label}>
          <i className={className} />
          {label}
        </span>
      ))}
    </div>
  );
}

export function StandingTable({
  caption,
  rows,
  names,
  compact = false,
  cutoff = false,
}: {
  caption: string;
  rows: Standing[];
  names: Record<string, string>;
  compact?: boolean;
  cutoff?: boolean;
}) {
  const bestWins = Math.max(0, ...rows.map(({ wins }) => wins));
  const columns: TableColumn<Standing>[] = [
    {
      id: "seed",
      label: "Seed",
      numeric: true,
      cell: (row) => (
        <span
          title={
            cutoff && row.seed <= 6
              ? "Playoffs"
              : cutoff && row.seed <= 10
                ? "Play-in"
                : undefined
          }
        >
          {row.seed}
        </span>
      ),
    },
    {
      id: "team",
      label: "Team",
      pinned: true,
      rowHeader: true,
      cell: (row) => <TeamLink abbr={row.team} name={names[row.team]} />,
    },
    {
      id: "w",
      label: "W",
      numeric: true,
      cell: ({ wins }) => (
        <span className={wins > 0 && wins === bestWins ? "font-semibold" : ""}>
          {wins}
        </span>
      ),
    },
    { id: "l", label: "L", numeric: true, cell: ({ losses }) => losses },
    {
      id: "pct",
      label: "Pct",
      numeric: true,
      cell: ({ winPct }) => fraction(winPct),
    },
    {
      id: "gb",
      label: "GB",
      numeric: true,
      cell: ({ gamesBack }) => <GamesBack value={gamesBack} />,
    },
  ];
  if (!compact)
    columns.push(
      {
        id: "streak",
        label: "Strk",
        cell: ({ streak }) => <Streak value={streak} />,
      },
      {
        id: "home",
        label: "Home",
        numeric: true,
        cell: (row) => `${String(row.homeWins)}–${String(row.homeLosses)}`,
      },
      {
        id: "away",
        label: "Away",
        numeric: true,
        cell: (row) => `${String(row.awayWins)}–${String(row.awayLosses)}`,
      },
      {
        id: "last10",
        label: "L10",
        numeric: true,
        cell: (row) =>
          `${String(row.lastTenWins)}–${String(row.lastTenLosses)}`,
      },
    );
  return rows.length ? (
    <>
      <div className="standings-table-shell">
        <DataTable
          rows={rows}
          columns={columns}
          caption={caption}
          rowKey={(row) => row.team}
          rowClass={cutoff ? cutoffClass : undefined}
        />
      </div>
      {cutoff && <CutoffLegend />}
    </>
  ) : (
    <Empty>Standings appear when the season is initialized.</Empty>
  );
}

export function scorePresentation(game: Game) {
  if (
    game.status !== "FINAL" ||
    !game.revealed ||
    game.awayScore === null ||
    game.homeScore === null
  ) {
    return {
      final: false as const,
      status: "Scheduled",
      label: `${game.awayTeam} at ${game.homeTeam}. Scheduled`,
    };
  }
  const overtime = game.overtimePeriods;
  const status =
    overtime > 0
      ? `Final · ${String(overtime > 1 ? overtime : "")}OT`
      : "Final";
  const spoken =
    overtime === 1
      ? " in overtime"
      : overtime > 1
        ? ` in ${String(overtime)} overtimes`
        : "";
  return {
    final: true as const,
    status,
    label: `${game.awayTeam} ${String(game.awayScore)}, ${game.homeTeam} ${String(game.homeScore)}. Final${spoken}`,
  };
}

export function releasedResults(games: Game[]) {
  return games.filter((game) => scorePresentation(game).final);
}

export function ScoreRows({
  game,
  records,
  presentation = scorePresentation(game),
}: {
  game: Game;
  records?: Record<string, Standing> | undefined;
  presentation?: ReturnType<typeof scorePresentation>;
}) {
  const { final } = presentation;
  const rows = [
    [game.awayTeam, game.awayScore, game.homeScore],
    [game.homeTeam, game.homeScore, game.awayScore],
  ] as const;
  return (
    <div className="score-rows">
      {rows.map(([team, score, other], index) => {
        const standing = records?.[team];
        const won = score !== null && other !== null && score > other;
        return (
          <div key={team} className="score-row">
            <TeamChip abbr={team} size={28} />
            <span className="text-muted score-side">
              {standing
                ? `${String(standing.wins)}–${String(standing.losses)}`
                : index === 0
                  ? "Away"
                  : "Home"}
            </span>
            {final && (
              <span className={`score ${won ? "text-text" : "text-muted"}`}>
                {score}
              </span>
            )}
          </div>
        );
      })}
    </div>
  );
}

export function ScoreTile({
  game,
  records,
  detail,
}: {
  game: Game;
  records?: Record<string, Standing> | undefined;
  detail?: string;
}) {
  const presentation = scorePresentation(game);
  const { status, label } = presentation;
  return (
    <Link
      to={`/games/${String(game.id)}`}
      className="panel score-tile"
      aria-label={detail ? `${detail}. ${label}` : label}
    >
      <div className="score-tile-head">
        <span className="eyebrow">
          {detail ? `${detail} · ${status}` : status}
        </span>
        <span className="text-muted" aria-hidden="true">
          ↗
        </span>
      </div>
      <ScoreRows game={game} records={records} presentation={presentation} />
    </Link>
  );
}

export function ScoreGrid({
  games,
  records,
}: {
  games: Game[];
  records?: Record<string, Standing> | undefined;
}) {
  return (
    <div className="score-grid">
      {games.map((game) => (
        <ScoreTile key={game.id} game={game} records={records} />
      ))}
    </div>
  );
}

export const transactionKinds: Partial<
  Record<AuditKind, readonly [tag: string, filter: string]>
> = {
  TRADE_APPROVED: ["Trade", "Approved trades"],
  TRADE_REVERTED: ["Trade", "Reverted trades"],
  FREE_AGENT_SIGNED: ["Sign", "Signings"],
  FREE_AGENT_LISTED: ["Free agency", "Free-agent listings"],
  PLAYER_RELEASED: ["Release", "Player releases"],
  DRAFT_SELECTION: ["Draft", "Draft selections"],
  DRAFT_PICK_RESOLVED: ["Draft", "Pick rulings"],
  DRAFT_PICK_PASSED: ["Draft", "Passed picks"],
  DRAFT_RESET: ["Draft", "Draft resets"],
  EXPANSION_SELECTION: ["Expansion", "Expansion picks"],
  INJURY_EDIT: ["Injury", "Injury updates"],
  ROSTER_EDIT: ["Roster", "Roster changes"],
  SETTINGS_EDIT: ["League", "League settings"],
  PHASE_CHANGE: ["League", "Phase changes"],
  POPULARITY_EDIT: ["League", "Popularity changes"],
};

export function TransactionFeed({ entries }: { entries: Transaction[] }) {
  return entries.length ? (
    <ul className="divide-y divide-line">
      {entries.map((entry) => (
        <li key={entry.id} className="transaction-row">
          <span className="badge uppercase">
            {Object.hasOwn(transactionKinds, entry.kind)
              ? (transactionKinds[entry.kind]?.[0] ?? "League")
              : "League"}
          </span>
          <div className="flex flex-wrap gap-1">
            {entry.teams.map((abbr) => (
              <TeamLink key={abbr} abbr={abbr} />
            ))}
          </div>
          <div className="transaction-summary">
            {entry.summary}
            {entry.playerSlug && (
              <PlayerLink
                className="transaction-player underline"
                slug={entry.playerSlug}
                summary={entry.summary}
              />
            )}
          </div>
          <span className="transaction-date text-xs whitespace-nowrap text-muted">
            Day {entry.simDay}
          </span>
        </li>
      ))}
    </ul>
  ) : (
    <Empty>League activity appears here as transactions are announced.</Empty>
  );
}

export function CapMeter({ cap, abbr }: { cap: Cap; abbr: string }) {
  const bar = useRef<HTMLDivElement>(null);
  const [width, setWidth] = useState(0);
  useEffect(() => {
    if (!bar.current || typeof ResizeObserver === "undefined") return;
    const observer = new ResizeObserver(([entry]) => {
      if (entry) setWidth(entry.contentRect.width);
    });
    observer.observe(bar.current);
    return () => {
      observer.disconnect();
    };
  }, []);
  const scale = Math.max(1, cap.limit, cap.used);
  const segmented = width >= scale * 6;
  const fill = (100 * Math.min(cap.used, cap.limit)) / scale;
  return (
    <div
      className="grid gap-2"
      style={{ "--team-primary": teamColor(abbr)?.primary } as CSSProperties}
    >
      <div className="flex flex-wrap justify-between gap-2">
        <span>
          <b>
            {cap.used} / {cap.limit}
          </b>{" "}
          <span className={cap.room < 0 ? "text-loss" : "text-muted"}>
            ·{" "}
            {cap.room < 0
              ? `${String(-cap.room)} over`
              : `${String(cap.room)} room`}
          </span>
        </span>
        <span className="text-muted">
          Roster{" "}
          <b className="text-text">
            {cap.rosterCount}/{cap.rosterMax}
          </b>
        </span>
      </div>
      <div
        ref={bar}
        className={`cap-bar ${segmented ? "cap-segmented" : ""} ${cap.room < 0 ? "cap-over" : ""}`}
        style={
          {
            background:
              cap.room < 0
                ? "linear-gradient(to right, var(--team-primary) var(--cap-fill), var(--color-loss) var(--cap-fill))"
                : undefined,
            "--cap-fill": `${String(fill)}%`,
            "--cap-step": segmented ? `${String(100 / scale)}%` : undefined,
          } as CSSProperties
        }
        aria-hidden="true"
      >
        {cap.used > 0 && cap.room > 0 && (
          <span className="absolute inset-y-0 left-[var(--cap-fill)] w-0.5 bg-text" />
        )}
        <span
          className={
            cap.room < 0
              ? "absolute -inset-y-[3px] left-[var(--cap-fill)] w-0.5 bg-text"
              : "cap-marker"
          }
        />
      </div>
    </div>
  );
}

export function SalaryPips({ cost }: { cost: number }) {
  return (
    <span className="salary-cost">
      <span>
        <span className="sr-only">Salary cost </span>
        {cost}
      </span>
      <span className="salary-pips" aria-hidden="true">
        {Array.from({ length: 4 }, (_, index) => (
          <i key={index} className={index < cost ? "bg-text" : "bg-rule"} />
        ))}
      </span>
    </span>
  );
}

export function seasonAge(
  birthDate: string | null | undefined,
  season: number | undefined,
  day = 1,
) {
  if (!birthDate || season === undefined) return null;
  const birth = new Date(birthDate);
  if (!Number.isFinite(birth.getTime())) return null;
  const today = new Date(Date.UTC(season, 9, 19 + Math.max(day, 1)));
  const year = today.getUTCFullYear();
  const birthday = Date.UTC(year, birth.getUTCMonth(), birth.getUTCDate());
  const age =
    year - birth.getUTCFullYear() - Number(today.getTime() < birthday);
  return age >= 0 ? age : null;
}

export const portraitTotals = [
  ["PTS", "points"],
  ["REB", "rebounds"],
  ["AST", "assists"],
  ["STL", "steals"],
  ["BLK", "blocks"],
] as const;

type PerGameTotal = (typeof portraitTotals)[number][1] | "minutes";

export function perGame(
  stats: SeasonStats | null | undefined,
  key: PerGameTotal,
) {
  return stats?.games
    ? decimal(Math.round((stats[key] * 10) / stats.games) / 10)
    : missing;
}

export function fieldGoalRate(stats: SeasonStats | null | undefined) {
  return stats?.fieldGoalsAttempted
    ? fraction(
        Math.round((stats.fieldGoalsMade * 1000) / stats.fieldGoalsAttempted) /
          1000,
      )
    : missing;
}

export function positionsFor(player: Player) {
  return [player.position, player.secondaryPosition].filter(Boolean).join("/");
}

export function PlayerPortrait({
  player,
  bio = player,
  season,
  day,
  stats,
  simulated,
  className = "",
}: {
  player: Player;
  bio?: Partial<Bio>;
  season?: number | undefined;
  day?: number | undefined;
  stats?: SeasonStats | null;
  simulated?: boolean | undefined;
  className?: string;
}) {
  const height = bio.heightInches;
  const age = seasonAge(bio.birthDate, season, day);
  const bioLine = [
    age !== null ? `Age ${String(age)}` : null,
    height
      ? `${String(Math.floor(height / 12))}′ ${String(height % 12)}″`
      : null,
    bio.weightLbs ? `${String(bio.weightLbs)} lb` : null,
  ]
    .filter(Boolean)
    .join(" · ");
  const metrics = [
    ...portraitTotals.map(([label, key]) => [label, perGame(stats, key)]),
    ["FG%", fieldGoalRate(stats)],
  ];
  const status = player.injured
    ? "Injured"
    : player.freeAgent
      ? "Free agent"
      : player.prospect
        ? "Prospect"
        : !player.team
          ? "Unassigned"
          : season !== undefined && bio.draftYear === season
            ? "Rookie"
            : "Active";
  const color = teamColor(player.team);
  return (
    <article
      className={`panel player-portrait ${className}`}
      style={
        {
          "--team-primary": color?.primary,
          "--team-on": color?.onPrimary,
        } as CSSProperties
      }
    >
      <div className="player-portrait-band">
        <TeamChip abbr={player.team ?? (player.freeAgent ? "FA" : undefined)} />
        <span className="eyebrow">{positionsFor(player)}</span>
      </div>
      <div className="player-portrait-body">
        <p className="player-number display">
          {player.jerseyNumber ?? missing}
        </p>
        <p className="display player-name">{player.name}</p>
        {bioLine && <p className="text-[12px] text-muted">{bioLine}</p>}
        <div className="mt-2 flex flex-wrap items-center justify-between gap-1">
          <SalaryPips cost={player.salaryCost} />
          <span className={`badge ${player.injured ? "text-loss" : ""}`}>
            {status}
          </span>
        </div>
        {stats && (
          <p className="mt-2 text-xs text-muted">
            {seasonLabel(stats.seasonYear)} ·{" "}
            {simulated ? "Simulation" : "NBA history"}
          </p>
        )}
        {stats !== undefined && (
          <dl className="mt-3 grid grid-cols-3 gap-2 border-t border-line pt-2">
            {metrics.map(([label, value]) => (
              <div key={label}>
                <dt className="eyebrow">{label}</dt>
                <dd className="font-semibold">{value}</dd>
              </div>
            ))}
          </dl>
        )}
      </div>
    </article>
  );
}

export function TeamSelect({
  names,
  value,
  onChange,
  error,
  retry,
  label = "Team",
  all = "All teams",
}: {
  names: Record<string, string>;
  value: string;
  onChange: (value: string) => void;
  error?: Error;
  retry?: () => void;
  label?: string;
  all?: string;
}) {
  return (
    <div className="min-w-0">
      <label className="form-label">
        <span>{label}</span>
        <select
          className="field"
          value={value}
          onChange={(event) => {
            onChange(event.target.value);
          }}
        >
          <option value="">{all}</option>
          {value && !Object.hasOwn(names, value) && (
            <option value={value}>{value}</option>
          )}
          {Object.entries(names)
            .sort((a, b) => a[1].localeCompare(b[1]))
            .map(([abbr, name]) => (
              <option key={abbr} value={abbr}>
                {abbr} · {name}
              </option>
            ))}
        </select>
      </label>
      {error && (
        <div className="cluster text-xs">
          <span role="alert">Team list unavailable</span>
          <button className="action" type="button" onClick={retry}>
            Retry teams
          </button>
        </div>
      )}
    </div>
  );
}

export function RowList({ children }: { children: ReactNode }) {
  return (
    <ul className="divide-y divide-line [&>li]:px-4 [&>li]:py-3">{children}</ul>
  );
}
