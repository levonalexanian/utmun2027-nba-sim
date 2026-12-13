import { useOverview } from "./office-shell";
import { useEffect, useId, useRef, useState } from "react";
import { useTeamNames } from "../public/data";
import type { Bid, OfficeFreeAgent } from "../api/types";
import { TeamLink, TeamSelect } from "../public/components";
import { OfficeQueryView } from "./query-view";
import {
  DataTable,
  Empty,
  ErrorPanel,
  PageTitle,
  Panel,
  TeamChip,
} from "../ui/ui";
import { words, missing } from "../ui/format";
import { playerSearchError, validPlayerSearch } from "../ui/player-search";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";
import { TeamOptions, searchText, submitAsync } from "./fields";

interface FormProps {
  refreshing: boolean;
  names: Record<string, string>;
}

function useAgencyQuery<T>(
  key: string,
  read: (signal: AbortSignal) => Promise<T>,
) {
  const { data } = useOverview();
  const revision =
    data &&
    `${String(data.status.seasonYear)}:${data.status.phase}:${String(data.audit[0]?.id ?? "none")}`;
  const previous = useRef(revision);
  const { retry, ...query } = useOfficeQuery(key, read, 0, "free-agency");
  useEffect(() => {
    if (previous.current && previous.current !== revision) retry();
    previous.current = revision;
  }, [revision, retry]);
  return { ...query, retry };
}

function AgentBids({
  entry,
  biddingOpen,
  maxSalary,
  refreshing,
  names,
}: FormProps & {
  entry: OfficeFreeAgent;
  biddingOpen: boolean;
  maxSalary: number | undefined;
}) {
  const action = useOfficeAction(
    "free-agency",
    "teams",
    "contracts",
    "trade-validation",
  );
  const [team, setTeam] = useState("");
  const [cost, setCost] = useState("");
  const [notes, setNotes] = useState("");
  const [reason, setReason] = useState("");
  const bidId = useId();
  const disabled = action.busy || refreshing;
  const available = biddingOpen && entry.status === "AVAILABLE";
  const pending = entry.bids.filter((bid) => bid.status === "PENDING");
  const highest = pending
    .filter((bid) => bid.valid)
    .reduce((max, bid) => Math.max(max, bid.salaryCost), 0);
  const eligible = (team: string) =>
    entry.allowedTeams.length === 0 || entry.allowedTeams.includes(team);
  const remaining = 2 - (entry.attemptsUsed[team] ?? 0);
  const previous = pending.find((bid) => bid.team === team);
  const outbid =
    !previous ||
    pending.some(
      (bid) => bid.team !== team && bid.salaryCost > previous.salaryCost,
    );
  const canBid = !!team && eligible(team) && !!cost && remaining > 0 && outbid;
  const showDecision = available && pending.length > 0;
  function decisions(bid: Bid) {
    return (
      <div className="cluster">
        {bid.valid && (
          <button
            type="button"
            className="action"
            aria-describedby={`${bidId}-${String(bid.id)}`}
            disabled={disabled}
            onClick={() =>
              void action.run(
                () => action.api.award(entry.id, bid.id, reason.trim()),
                "Player signed.",
                {
                  title: `Award ${entry.player.name} to ${bid.team}?`,
                  detail: `Salary cost ${String(bid.salaryCost)}. Remaining bids are closed.`,
                  label: "Award bid",
                },
              )
            }
          >
            Award
          </button>
        )}
        <button
          type="button"
          className="action"
          aria-describedby={`${bidId}-${String(bid.id)}`}
          disabled={disabled}
          onClick={() =>
            void action.run(
              () => action.api.rejectBid(entry.id, bid.id, reason.trim()),
              "Bid rejected.",
              {
                title: `Reject ${bid.team} bid ${String(bid.attempt)} for ${entry.player.name}?`,
                label: "Reject bid",
                detail: `Salary cost ${String(bid.salaryCost)}. This attempt still counts. Other bids stay open.`,
              },
              ["free-agency"],
            )
          }
        >
          Reject
        </button>
        <span className="sr-only" id={`${bidId}-${String(bid.id)}`}>
          {bid.team} bid {bid.attempt}
        </span>
      </div>
    );
  }
  return (
    <Panel
      title={entry.player.name}
      actions={<span className="badge">{words(entry.status)}</span>}
    >
      <div className="panel-pad stack grid-cols-1">
        <span className="sr-only" id={bidId}>
          {entry.player.name}
        </span>
        <div className="cluster">
          <span className="eyebrow">Allowed teams</span>
          {entry.allowedTeams.length ? (
            entry.allowedTeams.map((team) => (
              <TeamLink key={team} abbr={team} />
            ))
          ) : (
            <span>Unrestricted</span>
          )}
        </div>
        {entry.notes && (
          <p className="text-muted free-text whitespace-pre-wrap">
            {entry.notes}
          </p>
        )}
        {entry.signedTeam && (
          <div className="cluster">
            <TeamChip abbr={entry.signedTeam} />
            <span>Signed at {entry.salaryCost} cost</span>
          </div>
        )}
        {action.error && <ErrorPanel error={action.error} />}
        <p className="eyebrow">Bids · round {entry.bidRound}</p>
        {entry.bids.length ? (
          <div className="panel min-w-0">
            <DataTable
              caption={`${entry.player.name} free-agent bids`}
              rows={entry.bids}
              rowKey={(bid) => bid.id}
              columns={[
                {
                  id: "team",
                  label: "Team",
                  pinned: true,
                  cell: ({ team }) => <TeamChip abbr={team} size={20} />,
                },
                {
                  id: "attempt",
                  label: "Bid",
                  numeric: true,
                  cell: (bid) => bid.attempt,
                },
                {
                  id: "salary",
                  label: "Salary",
                  numeric: true,
                  cell: (bid) => bid.salaryCost,
                },
                {
                  id: "room",
                  label: "Cap room after",
                  numeric: true,
                  cell: (bid) => bid.capRoomAfter ?? missing,
                },
                {
                  id: "status",
                  label: "Status",
                  cell: (bid) =>
                    bid.status !== "PENDING" || !available ? (
                      words(bid.status)
                    ) : !bid.valid ? (
                      <span className="text-loss">× Invalid now</span>
                    ) : bid.salaryCost === highest ? (
                      <span className="badge">Highest valid</span>
                    ) : (
                      "✓ Valid"
                    ),
                },
                ...(entry.bids.some((bid) => bid.notes)
                  ? [
                      {
                        id: "notes",
                        label: "Note",
                        cell: (bid: Bid) => (
                          <div className="free-text w-48 whitespace-pre-wrap">
                            {bid.notes ?? missing}
                          </div>
                        ),
                      },
                    ]
                  : []),
                ...(showDecision
                  ? [
                      {
                        id: "action",
                        label: "Decision",
                        cell: (bid: Bid) =>
                          bid.status === "PENDING" ? decisions(bid) : missing,
                      },
                    ]
                  : []),
              ]}
            />
          </div>
        ) : (
          <p className="text-muted">
            No bids recorded in round {entry.bidRound}.
          </p>
        )}
        {available && (
          <>
            {Object.keys(entry.attemptsUsed).length > 0 && (
              <p className="text-muted">
                Bids left this season ·{" "}
                {Object.entries(entry.attemptsUsed)
                  .map(([abbr, used]) => `${abbr} ${String(2 - used)}`)
                  .join(" · ")}
              </p>
            )}
            <form
              aria-label={`Bid for ${entry.player.name}`}
              onSubmit={submitAsync(async (event) => {
                event.preventDefault();
                if (disabled || !canBid) return;
                if (
                  await action.run(
                    () =>
                      action.api.bid(entry.id, {
                        expectedBidRound: entry.bidRound,
                        team,
                        salaryCost: Number(cost),
                        notes: notes.trim(),
                      }),
                    "Free-agent bid recorded.",
                    undefined,
                    ["free-agency"],
                  )
                ) {
                  setCost("");
                  setNotes("");
                }
              })}
            >
              <fieldset
                className="flex flex-wrap items-end gap-3"
                disabled={disabled}
              >
                <TeamSelect
                  names={Object.fromEntries(
                    Object.entries(names).filter(([abbr]) => eligible(abbr)),
                  )}
                  value={team}
                  onChange={setTeam}
                  all="Choose a team"
                />
                <label className="form-label">
                  Bid salary
                  <input
                    className="field w-28"
                    type="number"
                    min={1}
                    max={maxSalary}
                    required
                    value={cost}
                    onChange={(event) => {
                      setCost(event.target.value);
                    }}
                  />
                </label>
                <label className="form-label flex-1 min-w-36">
                  Bid note
                  <input
                    className="field"
                    value={notes}
                    onChange={(event) => {
                      setNotes(event.target.value);
                    }}
                  />
                </label>
                <button
                  className="action primary"
                  aria-describedby={bidId}
                  disabled={!canBid}
                >
                  Record bid
                </button>
              </fieldset>
              {!outbid && remaining > 0 && (
                <p className="text-muted">
                  A higher competing offer is required before a rebid.
                </p>
              )}
              {team && (
                <p
                  className="mt-2 text-muted"
                  role={remaining ? "status" : "alert"}
                >
                  {remaining
                    ? `${team} has ${String(remaining)} ${remaining === 1 ? "bid" : "bids"} left this season.`
                    : "This team already used both bids for this player."}
                </p>
              )}
            </form>
            <div
              role="group"
              aria-label={`Decision for ${entry.player.name}`}
              className="flex flex-wrap items-end gap-3 border-t border-line pt-3"
            >
              <label className="form-label flex-1 min-w-36">
                Decision reason
                <input
                  className="field"
                  disabled={disabled}
                  value={reason}
                  onChange={(event) => {
                    setReason(event.target.value);
                  }}
                />
              </label>
              <button
                className="action danger"
                aria-describedby={bidId}
                type="button"
                disabled={disabled}
                onClick={() =>
                  void action.run(
                    () =>
                      action.api.closeFreeAgent(
                        entry.id,
                        reason.trim(),
                        entry.bidRound,
                      ),
                    "Listing closed.",
                    {
                      title: `Close ${entry.player.name} without signing?`,
                      detail: `${String(pending.length)} pending ${pending.length === 1 ? "bid" : "bids"} will be withdrawn.`,
                      content: reason.trim() && (
                        <p className="free-text">{reason.trim()}</p>
                      ),
                      label: "Close listing",
                      danger: true,
                    },
                    ["free-agency"],
                  )
                }
              >
                Close without signing
              </button>
            </div>
          </>
        )}
      </div>
    </Panel>
  );
}

function AnnouncePlayer({ refreshing, names }: FormProps) {
  const action = useOfficeAction("free-agency");
  const [search, setSearch] = useState("");
  const [slug, setSlug] = useState("");
  const [allowed, setAllowed] = useState<string[]>([]);
  const [notes, setNotes] = useState("");
  const term = search.trim();
  const validTerm = validPlayerSearch(term);
  const candidates = useAgencyQuery(
    "listing-candidates",
    action.api.freeAgentCandidates,
  );
  const matches =
    candidates.data?.players.filter(
      (player) =>
        searchText(player.name).includes(searchText(term)) ||
        player.slug.includes(searchText(term)),
    ) ?? [];
  const player = matches.find((player) => player.slug === slug);
  return (
    <Panel title="Announce a free agent">
      <form
        className="panel-pad"
        onSubmit={submitAsync(async (event) => {
          event.preventDefault();
          if (
            !player ||
            candidates.error ||
            candidates.refreshing ||
            refreshing ||
            action.busy
          )
            return;
          if (
            await action.run(
              () =>
                action.api.listFreeAgent({
                  playerSlug: player.slug,
                  allowedTeams: allowed,
                  notes: notes.trim(),
                }),
              "Free agent announced.",
              {
                title: `List ${player.name} for free agency?`,
                label: "Publish listing",
                detail: allowed.length
                  ? `Eligible teams · ${allowed.join(", ")}`
                  : "Unrestricted · all teams may bid.",
                content: notes.trim() && (
                  <p className="free-text">
                    Public listing note · {notes.trim()}
                  </p>
                ),
              },
            )
          ) {
            setSearch("");
            setSlug("");
            setAllowed([]);
            setNotes("");
          }
        })}
      >
        <fieldset className="stack" disabled={action.busy || refreshing}>
          {action.error && <ErrorPanel error={action.error} />}
          <label className="form-label">
            Search eligible players
            <input
              className="field"
              type="search"
              maxLength={80}
              value={search}
              onChange={(event) => {
                setSearch(event.target.value);
                setSlug("");
              }}
            />
          </label>
          {!validTerm && (
            <p role="alert" className="text-loss">
              {playerSearchError(term)}
            </p>
          )}
          {validTerm && term.length >= 2 && (
            <OfficeQueryView query={candidates}>
              {() =>
                matches.length ? (
                  <label className="form-label">
                    Player
                    <select
                      className="field"
                      value={slug}
                      onChange={(event) => {
                        setSlug(event.target.value);
                      }}
                      required
                    >
                      <option value="">Choose a player</option>
                      {matches.map((player) => (
                        <option value={player.slug} key={player.slug}>
                          {player.name}
                        </option>
                      ))}
                    </select>
                  </label>
                ) : (
                  <p className="text-muted">
                    No eligible players matched. Try a more specific name.
                  </p>
                )
              }
            </OfficeQueryView>
          )}
          <label className="form-label">
            Public listing note
            <input
              className="field"
              value={notes}
              onChange={(event) => {
                setNotes(event.target.value);
              }}
            />
          </label>
          <TeamSelect
            names={Object.fromEntries(
              Object.entries(names).filter(([team]) => !allowed.includes(team)),
            )}
            value=""
            label="Add an eligible team"
            onChange={(team) => {
              if (team) setAllowed([...allowed, team]);
            }}
            all="Unrestricted unless teams are added"
          />
          {!!allowed.length && (
            <div className="cluster">
              {allowed.map((team) => (
                <button
                  key={team}
                  type="button"
                  className="action"
                  onClick={() => {
                    setAllowed(allowed.filter((item) => item !== team));
                  }}
                >
                  Remove {team}
                </button>
              ))}
            </div>
          )}
          <button
            className="action justify-self-start"
            disabled={
              !player || candidates.refreshing || Boolean(candidates.error)
            }
          >
            Publish listing
          </button>
        </fieldset>
      </form>
    </Panel>
  );
}

export function FreeAgencyPage() {
  const { api } = useOffice();
  const overview = useOverview();
  const status = overview.data?.status;
  const teams = useTeamNames();
  const query = useAgencyQuery("office-agents", api.freeAgents);
  const settings = useOfficeQuery(
    "agents-settings",
    api.settings,
    15_000,
    "settings",
  );
  const [search, setSearch] = useState("");
  const [announcing, setAnnouncing] = useState<boolean>();
  return (
    <>
      <PageTitle
        title="Free agency"
        detail="Teams may rebid once after a higher competing offer."
      />
      {overview.error && (
        <ErrorPanel error={overview.error} retry={overview.retry} />
      )}
      <OfficeQueryView query={query}>
        {({ freeAgents, seasonYear }) => {
          const open =
            status?.seasonYear === seasonYear &&
            status.phase === "FREE_AGENCY" &&
            !status.tradeDeadlinePassed;
          const preseason =
            status?.seasonYear === seasonYear && status.phase === "OFFSEASON";
          const canAnnounce = open || preseason;
          const refreshing =
            query.refreshing ||
            overview.refreshing ||
            !!query.error ||
            !!overview.error ||
            !teams.data ||
            !!teams.error ||
            settings.refreshing ||
            !!settings.error ||
            settings.data?.seasonYear !== seasonYear;
          const matches = (entry: OfficeFreeAgent) =>
            searchText(entry.player.name).includes(searchText(search));
          return (
            <>
              {canAnnounce && <TeamOptions teams={teams}>{null}</TeamOptions>}
              {canAnnounce && settings.error && (
                <ErrorPanel error={settings.error} retry={settings.retry} />
              )}
              {canAnnounce ? (
                <div>
                  <button
                    type="button"
                    className="action"
                    aria-expanded={!!announcing}
                    onClick={() => {
                      setAnnouncing(!announcing);
                    }}
                  >
                    {preseason
                      ? "Announce or replace a free-agent listing"
                      : "Announce a free agent"}
                  </button>
                  {announcing !== undefined && (
                    <div hidden={!announcing}>
                      <AnnouncePlayer
                        key={seasonYear}
                        names={teams.names}
                        refreshing={refreshing}
                      />
                    </div>
                  )}
                </div>
              ) : (
                status?.seasonYear === seasonYear && (
                  <p className="text-muted">
                    Free-agent negotiations are closed.
                  </p>
                )
              )}
              <label className="form-label">
                Find a free agent
                <input
                  type="search"
                  className="field"
                  data-office-search
                  value={search}
                  onChange={(event) => {
                    setSearch(event.target.value);
                  }}
                />
              </label>
              {freeAgents.map((entry) => (
                <div
                  hidden={!matches(entry)}
                  className="min-w-0"
                  key={`${String(seasonYear)}:${String(entry.id)}:${String(entry.bidRound)}:${entry.status}:${entry.allowedTeams.join(",")}`}
                >
                  <AgentBids
                    entry={entry}
                    biddingOpen={open}
                    refreshing={refreshing}
                    names={teams.names}
                    maxSalary={settings.data?.maxIndividualSalary}
                  />
                </div>
              ))}
              {!freeAgents.some(matches) && (
                <Panel>
                  <Empty>
                    {search.trim()
                      ? "No free agents match this search."
                      : "Players appear after the League Office opens a listing."}
                  </Empty>
                </Panel>
              )}
            </>
          );
        }}
      </OfficeQueryView>
    </>
  );
}
