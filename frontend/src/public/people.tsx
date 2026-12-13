import { useEffect, useId, useRef, useState, type CSSProperties } from "react";
import { Link, useParams, useSearchParams } from "react-router";
import { positions, playerPools } from "../api/types";
import { api } from "../api/client";
import type { RosterPlayer, SeasonStats, Team } from "../api/types";
import { apiUrl } from "../api/transport";
import { useQuery } from "../api/use-query";
import { teamColor } from "../teams";
import { decimal, missing, seasonLabel, words } from "../ui/format";
import { QueryView } from "../ui/query-view";
import {
  DataTable,
  Empty,
  PageTitle,
  Panel,
  TeamChip,
  usePageTitle,
  type TableColumn,
} from "../ui/ui";
import {
  CapMeter,
  PlayerLink,
  PlayerPortrait,
  RowList,
  SalaryPips,
  ScoreGrid,
  TeamSelect,
  TransactionFeed,
  fieldGoalRate,
  perGame,
  positionsFor,
  portraitTotals,
  publicPoll,
} from "./components";
import {
  conferenceLabel,
  maxOffset,
  pageSize,
  parseInteger,
  useTeamNames,
  useTeams,
  withFilters,
  withPageFilter,
} from "./data";
import { PickDescription } from "./pick-description";
import { ResultsPage } from "./pagination";
import { playerSearchError, validPlayerSearch } from "../ui/player-search";
import { useLeagueStatus } from "../ui/status";
import "./people.css";

function groupTeams(teams: Team[]) {
  const groups = new Map<Team["conference"], Map<string, Team[]>>();
  for (const team of teams) {
    const divisions = groups.get(team.conference) ?? new Map<string, Team[]>();
    const members = divisions.get(team.division) ?? [];
    members.push(team);
    divisions.set(team.division, members);
    groups.set(team.conference, divisions);
  }
  return groups;
}

export function TeamsPage() {
  const query = useTeams();
  return (
    <>
      <PageTitle title="Teams" />
      <QueryView query={query}>
        {(teams) => (
          <div className="league-columns">
            {Array.from(groupTeams(teams), ([conference, divisions]) => (
              <section key={conference} className="stack content-start">
                <h2 className="text-[32px]">{conferenceLabel(conference)}</h2>
                {Array.from(divisions, ([division, members]) => (
                  <Panel title={words(division)} key={division}>
                    <div className="divide-y divide-line">
                      {members.map((team) => (
                        <Link
                          className="team-directory-row"
                          key={team.abbreviation}
                          to={`/teams/${team.abbreviation}`}
                          style={
                            {
                              "--team-primary": teamColor(team.abbreviation)
                                ?.primary,
                            } as CSSProperties
                          }
                        >
                          <TeamChip abbr={team.abbreviation} />
                          <span className="min-w-0">
                            <strong className="block">{team.name}</strong>
                            <span className="text-xs text-muted">
                              GM {team.gmName}
                            </span>
                          </span>
                          <span
                            className="ml-auto text-muted"
                            aria-hidden="true"
                          >
                            ↗
                          </span>
                        </Link>
                      ))}
                    </div>
                  </Panel>
                ))}
              </section>
            ))}
          </div>
        )}
      </QueryView>
    </>
  );
}

const rosterColumns = (maximum?: number): TableColumn<RosterPlayer>[] => [
  {
    id: "player",
    label: "Player",
    pinned: true,
    rowHeader: true,
    cell: (p) => <PlayerLink slug={p.slug} name={p.name} />,
    sort: (p) => p.name,
  },
  { id: "position", label: "Pos", cell: (p) => positionsFor(p) },
  {
    id: "role",
    label: "Role",
    cell: (p) => (p.isStarter ? "Starter" : "Bench"),
  },
  {
    id: "cost",
    label: "Cost",
    numeric: true,
    cell: (p) =>
      maximum && maximum !== 4 ? (
        `${String(p.salaryCost)} / ${String(maximum)}`
      ) : (
        <SalaryPips cost={p.salaryCost} />
      ),
    sort: (p) => p.salaryCost,
  },
  {
    id: "minutes",
    label: "Min target",
    numeric: true,
    cell: (p) => p.targetMinutes ?? missing,
    sort: (p) => p.targetMinutes,
  },
  {
    id: "overall",
    label: "OVR",
    numeric: true,
    cell: (p) => p.overall ?? missing,
    sort: (p) => p.overall,
  },
  {
    id: "status",
    label: "Status",
    cell: (p) =>
      p.injured ? <span className="text-loss">Injured</span> : missing,
  },
];

export function TeamPage() {
  const params = useParams();
  const abbr = (params.abbr ?? "").toUpperCase();
  const query = useQuery(
    apiUrl(`/teams/${encodeURIComponent(abbr)}`),
    (signal) => api.team(abbr, signal),
    publicPoll,
  );
  usePageTitle(query.data?.team.name ?? "Team");
  return (
    <QueryView query={query}>
      {({
        team,
        standing,
        cap,
        roster,
        picks,
        unassignedPicks = [],
        tactics,
        staff,
        recentGames,
        transactions,
      }) => (
        <>
          <header
            className="flex flex-wrap items-center gap-4 border-l-3 pl-4"
            style={{ borderColor: teamColor(team.abbreviation)?.primary }}
          >
            <TeamChip abbr={team.abbreviation} size={40} />
            <div className="grid gap-2">
              <p className="eyebrow">
                {conferenceLabel(team.conference)} · {words(team.division)}
              </p>
              <h1 className="text-[40px] sm:text-[48px]">{team.name}</h1>
              <div className="flex flex-wrap gap-x-3 gap-y-1 text-muted">
                <span>
                  {standing.wins}–{standing.losses}
                </span>
                <span>Regular season seed {standing.seed}</span>
                {standing.playoffSeed !== null && (
                  <span>Playoff seed {standing.playoffSeed}</span>
                )}
                <span>GM {team.gmName}</span>
              </div>
            </div>
          </header>
          <div
            className="team-detail-layout"
            style={
              {
                "--team-primary": teamColor(team.abbreviation)?.primary,
              } as CSSProperties
            }
          >
            <Panel
              title="Salary cap"
              actions={
                cap.maxIndividualSalary && (
                  <span className="eyebrow">
                    Individual max {cap.maxIndividualSalary}
                  </span>
                )
              }
              className="team-cap"
            >
              <div className="panel-pad">
                <CapMeter cap={cap} abbr={team.abbreviation} />
              </div>
            </Panel>
            <div className="stack team-games content-start">
              <Panel
                title="Roster"
                className="team-roster"
                actions={
                  <span className="eyebrow">{roster.length} players</span>
                }
              >
                {roster.length ? (
                  <DataTable
                    caption={`${team.name} roster`}
                    columns={rosterColumns(cap.maxIndividualSalary)}
                    rows={roster}
                    rowKey={(player) => player.slug}
                  />
                ) : (
                  <Empty>
                    {team.isExpansion
                      ? "The roster fills through the expansion draft and later signings."
                      : "Players appear once the opening roster is loaded."}
                  </Empty>
                )}
              </Panel>
              <Panel title="Recent games">
                <div className="p-3">
                  {recentGames.length ? (
                    <ScoreGrid games={recentGames} />
                  ) : (
                    <Empty>
                      Results appear after the team plays its first game.
                    </Empty>
                  )}
                </div>
              </Panel>
              <Panel title="Team transactions">
                <TransactionFeed entries={transactions} />
              </Panel>
            </div>
            <div className="stack team-details content-start">
              <Panel title="Draft picks">
                {picks.length ? (
                  <RowList>
                    {picks.map((pick) => (
                      <li key={pick.id}>
                        <PickDescription pick={pick} showStatus />
                      </li>
                    ))}
                  </RowList>
                ) : (
                  <Empty>Draft assets appear when assigned to this team.</Empty>
                )}
              </Panel>
              {unassignedPicks.length > 0 && (
                <Panel title="Unassigned draft rights">
                  <p className="panel-pad text-muted">
                    These picks originated with {team.abbreviation}. Ownership
                    is unresolved and the picks cannot be traded.
                  </p>
                  <RowList>
                    {unassignedPicks.map((pick) => (
                      <li key={pick.id}>
                        <PickDescription pick={pick} showStatus />
                      </li>
                    ))}
                  </RowList>
                </Panel>
              )}
              <Panel title="Tactics &amp; staff">
                {tactics && (
                  <dl className="panel-pad grid grid-cols-[1fr_auto] gap-2 text-[13px]">
                    <dt>Pace</dt>
                    <dd>{tactics.pace}</dd>
                    <dt>3-point emphasis</dt>
                    <dd>{tactics.threePointEmphasis}</dd>
                    <dt>Defensive focus</dt>
                    <dd>{words(tactics.defensiveFocus)}</dd>
                    <dt>Load management</dt>
                    <dd>{tactics.loadManagement}</dd>
                    <dt>Development plan</dt>
                    <dd>{words(tactics.developmentPlan)}</dd>
                  </dl>
                )}
                {tactics?.notes && (
                  <p className="free-text px-4 pb-4 text-muted">
                    {tactics.notes}
                  </p>
                )}
                {staff.length > 0 && (
                  <div className={tactics ? "border-t border-line" : undefined}>
                    <RowList>
                      {staff.map((member) => (
                        <li className="free-text" key={member.role}>
                          <span className="eyebrow">{words(member.role)}</span>
                          <p>{member.name ?? "Vacant"}</p>
                          <span className="text-xs text-muted">
                            Quality {member.quality}/10
                            {member.plan && ` · ${member.plan}`}
                          </span>
                        </li>
                      ))}
                    </RowList>
                  </div>
                )}
                {!tactics && !staff.length && (
                  <Empty>
                    Staff and tactics appear once the League Office assigns
                    them.
                  </Empty>
                )}
              </Panel>
            </div>
          </div>
        </>
      )}
    </QueryView>
  );
}

const pools = {
  ROSTER: "Rostered",
  FREE_AGENT: "Free agents",
  PROSPECT: "Prospects",
};

export function PlayersPage() {
  const [params, setParams] = useSearchParams();
  const raw = params.get("q") ?? "";
  const q = raw.trim();
  const [draft, setDraft] = useState(raw);
  const ownCommit = useRef<string>(undefined);
  const searchHelp = useId();
  const invalid = !validPlayerSearch(draft.trim());
  const team = params.get("team") ?? "";
  const position = positions.find((value) => value === params.get("position"));
  const pool = playerPools.find((value) => value === params.get("pool"));
  const offset = parseInteger(params.get("offset"), 0, maxOffset) ?? 0;
  const teams = useTeamNames();
  const filters = { q, team, position, pool, offset, limit: pageSize };

  useEffect(() => {
    if (
      (params.get("position") ?? undefined) !== position ||
      (params.get("pool") ?? undefined) !== pool
    ) {
      setParams(withFilters(params, { position, pool }), { replace: true });
    }
  }, [params, position, pool, setParams]);
  useEffect(() => {
    if (ownCommit.current !== raw) setDraft(raw);
    ownCommit.current = undefined;
  }, [raw]);
  useEffect(() => {
    const value = draft.trim();
    if (invalid || value === raw) return;
    const timer = window.setTimeout(() => {
      ownCommit.current = value;
      setParams(
        (previous) => withFilters(previous, { q: value, offset: undefined }),
        { replace: true },
      );
    }, 250);
    return () => {
      window.clearTimeout(timer);
    };
  }, [draft, invalid, raw, setParams]);

  function change(key: string, value: string | number) {
    setParams(withPageFilter(params, key, value));
  }
  return (
    <>
      <PageTitle
        title="Players"
        detail="Find rostered players, free agents and draft prospects."
      />
      <div className="panel panel-pad player-filters">
        <div>
          <label className="form-label">
            Search
            <input
              className="field"
              type="search"
              value={draft}
              onChange={(event) => {
                setDraft(event.target.value);
              }}
              aria-invalid={invalid}
              aria-describedby={invalid ? searchHelp : undefined}
              placeholder="Player name"
            />
          </label>
          {invalid && (
            <span id={searchHelp} role="alert">
              {playerSearchError(draft.trim())}
            </span>
          )}
        </div>
        <TeamSelect
          {...teams}
          value={team}
          onChange={(value) => {
            change("team", value);
          }}
        />
        <label className="form-label">
          Position
          <select
            className="field"
            value={position ?? ""}
            onChange={(event) => {
              change("position", event.target.value);
            }}
          >
            <option value="">All positions</option>
            {positions.map((value) => (
              <option key={value}>{value}</option>
            ))}
          </select>
        </label>
        <label className="form-label">
          Player pool
          <select
            className="field"
            value={pool ?? ""}
            onChange={(event) => {
              change("pool", event.target.value);
            }}
          >
            <option value="">All players</option>
            {playerPools.map((value) => (
              <option key={value} value={value}>
                {pools[value]}
              </option>
            ))}
          </select>
        </label>
      </div>
      {!invalid && validPlayerSearch(q) && (
        <PlayerResults
          filters={filters}
          change={(page) => {
            change("offset", page);
          }}
        />
      )}
    </>
  );
}

function PlayerResults({
  filters,
  change,
}: {
  filters: NonNullable<Parameters<typeof api.players>[0]> & { offset: number };
  change: (page: number) => void;
}) {
  const { status } = useLeagueStatus();
  const { offset } = filters;
  const query = useQuery(
    apiUrl("/players", filters),
    (signal) => api.players(filters, signal),
    publicPoll,
  );
  const count = query.data?.players.length;
  return (
    <>
      <p role="status" className="sr-only">
        {count !== undefined &&
          (count
            ? `${String(count)} players on this page`
            : "No matching players")}
      </p>
      <ResultsPage
        title="Player results"
        offset={offset}
        count={query.data?.players.length ?? 0}
        nextOffset={query.data?.nextOffset}
        change={change}
      >
        <QueryView query={query}>
          {({ players }) =>
            players.length ? (
              <div className="player-grid">
                {players.map((player) => (
                  <PlayerLink
                    className="portrait-link"
                    key={player.slug}
                    slug={player.slug}
                    name={player.name}
                  >
                    <PlayerPortrait
                      player={player}
                      season={status?.seasonYear}
                      day={status?.simDay}
                    />
                  </PlayerLink>
                ))}
              </div>
            ) : (
              <div className="panel">
                <Empty>
                  {offset > 0
                    ? "This page has no results."
                    : "No players match these filters."}
                </Empty>
              </div>
            )
          }
        </QueryView>
      </ResultsPage>
    </>
  );
}

type SeasonRow = SeasonStats & { simulated: boolean; teamCode: string };
const seasonColumns: TableColumn<SeasonRow>[] = [
  {
    id: "year",
    label: "Season",
    pinned: true,
    rowHeader: true,
    cell: (stats) => (
      <span className={stats.simulated ? "text-accent font-semibold" : ""}>
        {seasonLabel(stats.seasonYear)}{" "}
        {stats.simulated && <span className="badge current">SIM</span>}
      </span>
    ),
  },
  { id: "team", label: "Team", cell: (stats) => stats.teamCode },
  { id: "gp", label: "GP", numeric: true, cell: (stats) => stats.games },
  {
    id: "minutes",
    label: "MPG",
    numeric: true,
    cell: (stats) => perGame(stats, "minutes"),
  },
  ...portraitTotals.map(([label, key]) => ({
    id: key,
    label: `${label.charAt(0)}PG`,
    numeric: true,
    cell: (stats: SeasonRow) => perGame(stats, key),
  })),
  { id: "fg", label: "FG%", numeric: true, cell: fieldGoalRate },
];

function HistoryReason({ reason }: { reason: string | null }) {
  if (!reason)
    return (
      <Empty>Season statistics appear after the player logs minutes.</Empty>
    );
  const source = /https?:\/\/\S+$/.exec(reason)?.[0];
  return (
    <Empty>
      <span className="free-text">
        {source ? reason.slice(0, -source.length) : reason}
      </span>
      {source && (
        <a
          className="inline-flex min-h-11 items-center underline"
          href={source}
        >
          Player history source
        </a>
      )}
    </Empty>
  );
}

export function PlayerPage() {
  const { slug = "" } = useParams();
  const { status } = useLeagueStatus();
  const query = useQuery(
    apiUrl(`/players/${encodeURIComponent(slug)}`),
    (signal) => api.player(slug, signal),
    publicPoll,
  );
  const profile = query.data?.player;
  return (
    <>
      <PageTitle
        title={profile?.name ?? "Player profile"}
        detail={profile && `Player profile · ${positionsFor(profile)}`}
        actions={
          profile?.team && (
            <Link className="action" to={`/teams/${profile.team}`}>
              View {profile.team} roster
            </Link>
          )
        }
      />
      <QueryView query={query}>
        {({
          player,
          bio,
          contract,
          ratings,
          historicalStats,
          seasonStats,
          gameLog,
        }) => {
          const rows: SeasonRow[] = [
            ...seasonStats.map((row) => ({
              ...row,
              simulated: true,
              teamCode: "League total",
            })),
            ...historicalStats.map((row) => ({ ...row, simulated: false })),
          ].sort(
            (a, b) =>
              b.seasonYear - a.seasonYear ||
              Number(b.simulated) - Number(a.simulated) ||
              Number(b.teamCode === "TOT") - Number(a.teamCode === "TOT"),
          );
          const cardStats = rows.find((row) => row.games > 0);
          const draftYear = player.prospect
            ? (bio.draftClassYear ?? bio.draftYear)
            : bio.draftYear;
          return (
            <>
              <div className="player-profile-layout">
                <div className="stack content-start">
                  <PlayerPortrait
                    player={player}
                    bio={bio}
                    season={status?.seasonYear}
                    day={status?.simDay}
                    stats={cardStats ?? null}
                    simulated={cardStats?.simulated}
                    className="player-portrait-xl"
                  />
                  <Panel title="Player file">
                    <dl className="free-text panel-pad grid grid-cols-2 gap-2 text-[13px]">
                      <dt>NBA experience through 2025–26</dt>
                      <dd>
                        {bio.yearsPro}{" "}
                        {bio.yearsPro === 1 ? "season" : "seasons"}
                      </dd>
                      <dt>Country</dt>
                      <dd>{bio.country ?? missing}</dd>
                      <dt>College</dt>
                      <dd>{bio.college ?? missing}</dd>
                      <dt>Pre-NBA team or school</dt>
                      <dd>{bio.previousTeam ?? missing}</dd>
                      <dt>{player.prospect ? "Draft class" : "Draft"}</dt>
                      <dd>
                        {draftYear ?? missing}
                        {bio.draftPickNumber &&
                          ` · #${String(bio.draftPickNumber)}`}
                      </dd>
                      <dt>Active cap charge</dt>
                      <dd>{player.activeSalaryCost ?? missing}</dd>
                      <dt>Contract value</dt>
                      <dd>{contract?.salaryCost ?? missing}</dd>
                      <dt>Overall rating</dt>
                      <dd>{ratings?.overall ?? missing}</dd>
                    </dl>
                  </Panel>
                </div>
                <div className="stack content-start">
                  <Panel title="Season history">
                    {rows.length ? (
                      <DataTable
                        caption="Season statistics"
                        columns={seasonColumns}
                        rows={rows}
                        rowKey={(row) =>
                          `${String(row.simulated)}:${String(row.seasonYear)}:${row.teamCode}`
                        }
                      />
                    ) : (
                      <HistoryReason reason={bio.noHistoryReason} />
                    )}
                  </Panel>
                  <Panel
                    title="Simulation game log"
                    actions={
                      <span className="eyebrow">
                        Latest 25 games of the current season
                      </span>
                    }
                  >
                    {gameLog.length ? (
                      <DataTable
                        caption="Simulation game log"
                        rows={gameLog}
                        rowKey={({ game }) => game.id}
                        columns={[
                          {
                            id: "game",
                            label: "Game",
                            pinned: true,
                            rowHeader: true,
                            cell: ({ game }) => (
                              <Link to={`/games/${String(game.id)}`}>
                                Day {game.day} · {game.awayTeam} at{" "}
                                {game.homeTeam}
                              </Link>
                            ),
                          },
                          {
                            id: "team",
                            label: "Team",
                            cell: ({ team }) => team,
                          },
                          {
                            id: "minutes",
                            label: "MIN",
                            numeric: true,
                            cell: ({ line }) =>
                              line.dnpReason
                                ? `DNP · ${line.dnpReason}`
                                : decimal(line.minutes),
                          },
                          {
                            id: "points",
                            label: "PTS",
                            numeric: true,
                            cell: ({ line }) =>
                              line.dnpReason ? missing : line.points,
                          },
                          {
                            id: "rebounds",
                            label: "REB",
                            numeric: true,
                            cell: ({ line }) =>
                              line.dnpReason ? missing : line.rebounds,
                          },
                          {
                            id: "assists",
                            label: "AST",
                            numeric: true,
                            cell: ({ line }) =>
                              line.dnpReason ? missing : line.assists,
                          },
                        ]}
                      />
                    ) : (
                      <Empty>
                        Game logs appear after the player is included in a
                        revealed box score.
                      </Empty>
                    )}
                  </Panel>
                </div>
              </div>
            </>
          );
        }}
      </QueryView>
    </>
  );
}
