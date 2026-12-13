import { Link, useSearchParams } from "react-router";
import { api } from "../api/client";
import {
  auditKinds,
  type AuditKind,
  type LeaderStat,
  type Leaders,
  type Popularity,
} from "../api/types";
import { apiUrl } from "../api/transport";
import { useQuery } from "../api/use-query";
import { fraction, seasonLabel, words } from "../ui/format";
import { QueryView } from "../ui/query-view";
import { useLeagueStatus } from "../ui/status";
import {
  Empty,
  PageTitle,
  Panel,
  ScrollRegion,
  TeamChip,
  usePageTitle,
} from "../ui/ui";
import {
  PlayerLink,
  ScoreTile,
  StandingTable,
  TeamLink,
  TeamSelect,
  TransactionFeed,
  publicPoll,
  releasedResults,
  transactionKinds,
} from "./components";
import {
  conferenceLabel,
  maxOffset,
  pageSize,
  parseInteger,
  useStandings,
  recordsByTeam,
  useLatestResults,
  useTeamNames,
  withFilters,
  withPageFilter,
} from "./data";
import { ResultsPage, usePageFocus } from "./pagination";
import {
  PopularityChart,
  PopularityDelta,
  PopularityMeter,
} from "./popularity";
import "./competition.css";
import "./league.css";

const leaderStatLabels: Record<LeaderStat, string> = {
  PTS: "Points per game",
  REB: "Rebounds per game",
  AST: "Assists per game",
  STL: "Steals per game",
  BLK: "Blocks per game",
  TOV: "Turnovers per game",
  MIN: "Minutes per game",
  FG_PCT: "Field goal %",
  THREE_PCT: "3-point %",
  FT_PCT: "Free throw %",
};

function LeaderList({
  data,
  compact = false,
}: {
  data: Leaders;
  compact?: boolean;
}) {
  const maximum = Math.max(...data.leaders.map(({ value }) => value), 0.01);
  return data.leaders.length ? (
    <ol className={`leader-list ${compact ? "leader-list-compact" : ""}`}>
      {data.leaders.map(({ rank, player, games, value }) => (
        <li key={player.slug}>
          <span className="leader-rank">{rank}</span>
          <PlayerLink
            className="leader-name"
            name={player.name}
            slug={player.slug}
          >
            <TeamChip abbr={player.team} size={20} />
            <span>{player.name}</span>
          </PlayerLink>
          {!compact && <span className="text-muted">{games} GP</span>}
          <div className="leader-value">
            <span
              aria-hidden="true"
              style={{
                width: `${String(Math.max(0, (100 * value) / maximum))}%`,
              }}
            />
            <strong className="score">
              {data.stat.endsWith("PCT") ? fraction(value) : value.toFixed(1)}
            </strong>
          </div>
        </li>
      ))}
    </ol>
  ) : (
    <Empty>Leaders appear when players reach the qualification minimum.</Empty>
  );
}

export function LeadersPage() {
  const [params, setParams] = useSearchParams();
  const key = params.get("stat") ?? "PTS";
  const stat = (
    Object.hasOwn(leaderStatLabels, key) ? key : "PTS"
  ) as LeaderStat;
  const query = useQuery(
    apiUrl("/leaders", { stat, limit: 20 }),
    (signal) => api.leaders({ stat, limit: 20 }, signal),
    publicPoll,
  );
  return (
    <>
      <PageTitle
        title="League leaders"
        detail={
          query.data
            ? `Top 20 · Minimum ${String(query.data.minGames)} games`
            : "Top 20 qualified players by statistic."
        }
      />
      <div className="cluster" role="group" aria-label="Leaderboard statistic">
        {Object.entries(leaderStatLabels).map(([metric, name]) => (
          <button
            type="button"
            className="action"
            aria-pressed={metric === stat}
            key={metric}
            onClick={() => {
              setParams({ stat: metric });
            }}
          >
            {name}
          </button>
        ))}
      </div>
      <QueryView query={query}>
        {(data) => (
          <Panel title={leaderStatLabels[stat]}>
            <LeaderList data={data} />
          </Panel>
        )}
      </QueryView>
    </>
  );
}

function useFeedSeason(params: URLSearchParams) {
  const { status } = useLeagueStatus();
  const current = status?.seasonYear;
  const season = parseInteger(params.get("season"), 2026, current ?? 2028);
  return { season, current };
}

function SeasonSelect({
  season,
  current,
  change,
}: {
  season?: number | undefined;
  current?: number | undefined;
  change: (value: string) => void;
}) {
  return (
    <label className="form-label">
      Season
      <select
        className="field"
        value={season ?? ""}
        onChange={(event) => {
          change(event.target.value);
        }}
      >
        <option value="">Current season</option>
        {Array.from({ length: (current ?? season ?? 2025) - 2025 }, (_, i) => (
          <option key={i} value={2026 + i}>
            {seasonLabel(2026 + i)}
          </option>
        ))}
      </select>
    </label>
  );
}

const historySize = 50;

function usePopularity(season?: number, offset = 0) {
  const filters = { season, offset: offset || undefined, limit: historySize };
  return useQuery(
    apiUrl("/popularity", filters),
    (signal) => api.popularity(signal, filters),
    publicPoll,
  );
}

function CurrentReading({ data }: { data: Popularity }) {
  return (
    <Panel title="Current reading">
      <div className="panel-pad">
        <PopularityMeter data={data} />
      </div>
    </Panel>
  );
}

function LiveMeter() {
  const query = usePopularity();
  return (
    <QueryView query={query}>
      {(data) => <CurrentReading data={data} />}
    </QueryView>
  );
}

export function PopularityPage() {
  const [params, setParams] = useSearchParams();
  const offset = parseInteger(params.get("offset"), 0, maxOffset) ?? 0;
  const { season, current } = useFeedSeason(params);
  const historySeason = season === current ? undefined : season;
  const query = usePopularity(historySeason, offset);
  const live = historySeason === undefined && !offset;
  const { heading, goTo } = usePageFocus(offset, !!query.data, (page) => {
    setParams(withFilters(params, { offset: page || undefined }));
  });
  const year = season ?? current;
  return (
    <>
      <PageTitle
        title="League popularity"
        detail="The League Office records a reason for every change."
        actions={
          <SeasonSelect
            season={season}
            current={current}
            change={(value) => {
              setParams(withPageFilter(params, "season", value));
            }}
          />
        }
      />
      {!live && <LiveMeter />}
      <QueryView query={query}>
        {(data) => {
          const nextOffset = data.nextOffset;
          return (
            <>
              {live && <CurrentReading data={data} />}
              <h2 className="text-[24px]" tabIndex={-1} ref={heading}>
                Popularity history{year && ` · ${seasonLabel(year)}`}
              </h2>
              {!!data.history.length && (
                <Panel title="Changes on this page">
                  <div className="panel-pad">
                    <PopularityChart data={data} />
                  </div>
                </Panel>
              )}
              <Panel title="Logged changes">
                {data.history.length ? (
                  <ol className="divide-y divide-line">
                    {[...data.history].reverse().map((entry) => (
                      <li
                        key={entry.id}
                        className="panel-pad flex items-start gap-3"
                      >
                        <PopularityDelta
                          value={entry.newValue - entry.previousValue}
                        />
                        <div className="free-text">
                          <strong>{entry.reason}</strong>
                          <p className="text-muted text-sm">
                            {entry.previousValue} → {entry.newValue} ·{" "}
                            <time dateTime={entry.createdAt}>
                              {new Date(entry.createdAt).toLocaleDateString()}
                            </time>
                          </p>
                        </div>
                      </li>
                    ))}
                  </ol>
                ) : (
                  <Empty>
                    {offset
                      ? "This page has no changes."
                      : "No popularity changes were recorded this season."}
                  </Empty>
                )}
                {(offset > 0 || data.nextOffset != null) && (
                  <div className="panel-pad cluster">
                    {offset > 0 && (
                      <button
                        className="action"
                        type="button"
                        onClick={() => {
                          goTo(Math.max(0, offset - historySize));
                        }}
                      >
                        Newer changes
                      </button>
                    )}
                    {nextOffset != null && nextOffset <= maxOffset && (
                      <button
                        className="action"
                        type="button"
                        onClick={() => {
                          goTo(nextOffset);
                        }}
                      >
                        Older changes
                      </button>
                    )}
                  </div>
                )}
              </Panel>
            </>
          );
        }}
      </QueryView>
    </>
  );
}

export function TransactionsPage() {
  const [params, setParams] = useSearchParams();
  const team = params.get("team") ?? "";
  const selectedKind = params.get("kind");
  const kind: AuditKind | "" =
    auditKinds.find(
      (kind) => kind === selectedKind && transactionKinds[kind],
    ) ?? "";
  const offset = parseInteger(params.get("offset"), 0, maxOffset) ?? 0;
  const teams = useTeamNames();
  const { season, current } = useFeedSeason(params);
  const filters = { season, team, kind, offset, limit: pageSize };
  const query = useQuery(
    apiUrl("/transactions", filters),
    (signal) => api.transactions(filters, signal),
    publicPoll,
  );
  function change(key: string, value: string | number) {
    setParams(withPageFilter(params, key, value));
  }
  return (
    <>
      <PageTitle
        title="Transactions"
        detail={
          query.data &&
          `${seasonLabel(query.data.seasonYear)} · Official league activity and roster moves.`
        }
      />
      <div className="panel panel-pad flex flex-wrap items-end gap-3">
        <SeasonSelect
          season={season}
          current={current}
          change={(value) => {
            change("season", value);
          }}
        />
        <TeamSelect
          {...teams}
          value={team}
          onChange={(value) => {
            change("team", value);
          }}
        />
        <label className="form-label">
          Transaction type
          <select
            className="field"
            value={kind}
            onChange={(event) => {
              change("kind", event.target.value);
            }}
          >
            <option value="">All types</option>
            {Object.entries(transactionKinds).map(([key, [, label]]) => (
              <option key={key} value={key}>
                {label}
              </option>
            ))}
          </select>
        </label>
      </div>
      <ResultsPage
        title="League activity"
        offset={offset}
        count={query.data?.transactions.length ?? 0}
        nextOffset={query.data?.nextOffset}
        change={(page) => {
          change("offset", page);
        }}
      >
        <div className="panel">
          <QueryView query={query}>
            {({ transactions }) => {
              if (transactions.length || (!offset && !team && !kind))
                return <TransactionFeed entries={transactions} />;
              return (
                <div className="panel-pad">
                  <p className="text-muted">
                    {offset
                      ? "This page has no transactions."
                      : "No transactions match these filters."}
                  </p>
                  {(team || kind) && (
                    <button
                      className="action mt-3"
                      type="button"
                      onClick={() => {
                        setParams(
                          withFilters(params, {
                            team: undefined,
                            kind: undefined,
                            offset: undefined,
                          }),
                        );
                      }}
                    >
                      Clear filters
                    </button>
                  )}
                </div>
              );
            }}
          </QueryView>
        </div>
      </ResultsPage>
    </>
  );
}

export function FreeAgentsPage() {
  const { status } = useLeagueStatus();
  const bidsOpen =
    status?.phase === "FREE_AGENCY" && !status.tradeDeadlinePassed;
  const query = useQuery("/api/free-agents", api.freeAgents, publicPoll);
  return (
    <>
      <PageTitle
        title="Free agents"
        detail={
          !status
            ? "Checking bidding window…"
            : bidsOpen
              ? "Bids are open."
              : "Bids are closed."
        }
        actions={
          query.data?.maxIndividualSalary && (
            <span className="eyebrow">
              Individual maximum {query.data.maxIndividualSalary}
            </span>
          )
        }
      />
      <QueryView query={query}>
        {({ freeAgents }) =>
          ["AVAILABLE", "SIGNED"].map((status) => {
            const entries = freeAgents.filter(
              (entry) => entry.status === status,
            );
            return (
              <Panel
                key={status}
                title={
                  status === "AVAILABLE" ? "Available pool" : "Signed results"
                }
              >
                {entries.length ? (
                  <ul className="divide-y divide-line">
                    {entries.map((entry) => (
                      <li key={entry.id} className="agent-row">
                        <PlayerLink
                          className="min-h-11 inline-flex items-center font-semibold hover:underline"
                          slug={entry.player.slug}
                          name={entry.player.name}
                        />
                        <span className="badge">{entry.player.position}</span>
                        <span className="text-muted">
                          Salary cost{" "}
                          {entry.salaryCost ?? entry.player.salaryCost}
                        </span>
                        {entry.signedTeam ? (
                          <TeamLink abbr={entry.signedTeam} />
                        ) : entry.allowedTeams.length ? (
                          <div className="cluster">
                            <span className="text-muted">Eligible</span>
                            {entry.allowedTeams.map((abbr) => (
                              <TeamLink key={abbr} abbr={abbr} />
                            ))}
                          </div>
                        ) : (
                          <span className="text-muted">Unrestricted</span>
                        )}
                        {entry.notes && status === "AVAILABLE" && (
                          <span className="free-text col-span-full text-muted">
                            {entry.notes}
                          </span>
                        )}
                      </li>
                    ))}
                  </ul>
                ) : (
                  <Empty>
                    {status === "AVAILABLE"
                      ? bidsOpen
                        ? "No available players remain in this bidding window."
                        : "No free agents are listed."
                      : "Signings appear here when the League Office awards a contract."}
                  </Empty>
                )}
              </Panel>
            );
          })
        }
      </QueryView>
    </>
  );
}

function MiniLeaders({ stat }: { stat: LeaderStat }) {
  const query = useQuery(
    apiUrl("/leaders", { stat, limit: 5 }),
    (signal) => api.leaders({ stat, limit: 5 }, signal),
    publicPoll,
  );
  return (
    <Panel title={leaderStatLabels[stat]}>
      <QueryView query={query}>
        {(data) => <LeaderList data={data} compact />}
      </QueryView>
    </Panel>
  );
}

export function HomePage() {
  const { status } = useLeagueStatus();
  usePageTitle("Home");
  const { names } = useTeamNames();
  const standings = useStandings();
  const results = useLatestResults(publicPoll);
  const transactions = useQuery(
    apiUrl("/transactions", { limit: 10 }),
    (signal) => api.transactions({ limit: 10 }, signal),
    publicPoll,
  );
  const popularity = usePopularity();
  const records = recordsByTeam(
    standings.data?.seasonYear === results.data?.seasonYear
      ? standings.data
      : undefined,
  );
  return (
    <>
      <header className="home-header panel">
        <div className="home-title">
          <p className="eyebrow">UTMUN 2027 · The NBA</p>
          <h1>The League</h1>
          <p>
            {status
              ? `${seasonLabel(status.seasonYear)} · ${words(status.phase)}`
              : "Committee basketball simulation"}
          </p>
        </div>
        <div className="home-popularity">
          <Link to="/popularity" className="home-section-link">
            <h2 className="text-[24px]">League popularity</h2>
            <span aria-hidden="true">↗</span>
          </Link>
          <QueryView query={popularity} rows={2}>
            {(data) => <PopularityMeter data={data} />}
          </QueryView>
        </div>
      </header>
      <section className="grid gap-3">
        <div className="home-section-link">
          <div className="cluster">
            <h2 className="text-[32px]">Latest results</h2>
            {results.data?.day != null && (
              <span className="badge">Day {results.data.day}</span>
            )}
          </div>
          <Link
            className="action"
            to={
              results.data?.day != null
                ? `/schedule?day=${String(results.data.day)}&season=${String(results.data.seasonYear)}`
                : "/schedule"
            }
          >
            Full schedule <span aria-hidden="true">↗</span>
          </Link>
        </div>
        <QueryView query={results}>
          {({ games }) => {
            const finals = releasedResults(games);
            return finals.length ? (
              <>
                {finals.length > 6 && (
                  <p className="text-sm text-muted">
                    Showing 6 of {finals.length} results.
                  </p>
                )}
                <ScrollRegion className="results-rail" label="Latest results">
                  {finals.slice(0, 6).map((game) => (
                    <ScoreTile key={game.id} game={game} records={records} />
                  ))}
                </ScrollRegion>
              </>
            ) : (
              <div className="panel">
                <Empty>
                  Final scores appear after the first games are released.
                </Empty>
              </div>
            );
          }}
        </QueryView>
      </section>
      <section className="grid gap-3">
        <div className="home-section-link">
          <h2 className="text-[32px]">Standings</h2>
          <Link className="action" to="/standings">
            Full standings <span aria-hidden="true">↗</span>
          </Link>
        </div>
        <QueryView query={standings} rows={6}>
          {({ conferences }) => (
            <div className="league-columns">
              {conferences.map(({ conference, teams }) => (
                <Panel
                  key={conference}
                  title={conferenceLabel(conference)}
                  actions={<span className="eyebrow">Top six</span>}
                >
                  <StandingTable
                    caption={conferenceLabel(conference)}
                    rows={teams.slice(0, 6)}
                    names={names}
                    compact
                  />
                </Panel>
              ))}
            </div>
          )}
        </QueryView>
      </section>
      <section className="grid gap-3">
        <div className="home-section-link">
          <h2 className="text-[32px]">Stat leaders</h2>
          <Link className="action" to="/leaders">
            All leaders <span aria-hidden="true">↗</span>
          </Link>
        </div>
        <div className="home-leaders">
          <MiniLeaders stat="PTS" />
          <MiniLeaders stat="REB" />
          <MiniLeaders stat="AST" />
        </div>
      </section>
      <Panel
        title="Latest transactions"
        actions={
          <Link className="action" to="/transactions">
            All transactions <span aria-hidden="true">↗</span>
          </Link>
        }
      >
        <QueryView query={transactions}>
          {({ transactions }) => <TransactionFeed entries={transactions} />}
        </QueryView>
      </Panel>
    </>
  );
}
