import { useOverview } from "./office-shell";
import { useEffect, useRef, useState } from "react";
import { api } from "../api/client";
import { ApiError } from "../api/transport";
import type { Expansion, PlayerCard } from "../api/types";
import { useTeamNames } from "../public/data";
import { OfficeQueryView } from "./query-view";
import { Empty, ErrorPanel, PageTitle, Panel, TeamChip } from "../ui/ui";
import { useOffice, useOfficeAction, useOfficeQuery } from "./context";
import { TeamOptions, searchText, sentence } from "./fields";

interface Edit {
  previous: string[];
  selected: string[];
}

function ProtectionForm({
  team,
  saved,
  edit,
  update,
}: {
  team: string;
  saved: string[];
  edit: Edit | undefined;
  update: (edit?: Edit) => void;
}) {
  const action = useOfficeAction(
    "expansion",
    "teams",
    "draft",
    "trade-validation",
  );
  const roster = useOfficeQuery(
    `protect:${team}`,
    (signal) => api.team(team, signal),
    0,
    "teams",
  );
  const selected = edit?.selected ?? saved;
  const conflict =
    edit !== undefined &&
    JSON.stringify(edit.previous) !== JSON.stringify(saved);
  function setEdited(next: string[]) {
    const previous = edit?.previous ?? saved;
    update(
      next.length === previous.length &&
        next.every((slug) => previous.includes(slug))
        ? undefined
        : { previous, selected: next },
    );
  }
  async function save() {
    if (!edit || conflict) return;
    if (
      await action.run(
        () => action.api.protections(team, selected, edit.previous),
        `${team} protections saved.`,
      )
    )
      update();
    else action.refresh(["expansion"]);
  }
  return (
    <OfficeQueryView query={roster} rows={5}>
      {({ roster }) => (
        <>
          <p className="eyebrow">Protected players · {selected.length}/8</p>
          <ul className="office-scroll-list divide-y divide-line">
            {roster.map((player) => (
              <li key={player.slug}>
                <label className="flex min-h-11 items-center gap-2">
                  <input
                    type="checkbox"
                    className="accent-accent"
                    checked={selected.includes(player.slug)}
                    disabled={
                      action.busy ||
                      conflict ||
                      (selected.length >= 8 && !selected.includes(player.slug))
                    }
                    onChange={(event) => {
                      setEdited(
                        event.target.checked
                          ? [...selected, player.slug]
                          : selected.filter((slug) => slug !== player.slug),
                      );
                    }}
                  />
                  <span>{player.name}</span>
                </label>
              </li>
            ))}
          </ul>
          {action.error && <ErrorPanel error={action.error} />}
          {conflict && (
            <p role="alert">
              Another operator changed {team} protections. Discard these edits
              to review the saved list.
            </p>
          )}
          {edit && (
            <button
              type="button"
              className="action"
              disabled={action.busy}
              onClick={() => {
                update();
              }}
            >
              Discard edits
            </button>
          )}
          <button
            type="button"
            className="action primary"
            disabled={
              selected.length !== 8 ||
              action.busy ||
              !edit ||
              conflict ||
              selected.every((slug, index) => slug === saved[index])
            }
            onClick={() => {
              void save();
            }}
          >
            Save protected eight
          </button>
        </>
      )}
    </OfficeQueryView>
  );
}

function LockedProtections({
  protection,
}: {
  protection: Expansion["protections"][number] | undefined;
}) {
  const slugs = protection?.playerSlugs ?? [];
  return (
    <>
      <p className="eyebrow">Protected players · {slugs.length}/8</p>
      <ul className="office-scroll-list divide-y divide-line">
        {slugs.map((slug) => (
          <li key={slug}>
            <label className="flex min-h-11 items-center gap-2">
              <input
                type="checkbox"
                className="accent-accent"
                checked
                disabled
              />
              <span>{protection?.playerNames?.[slug] ?? slug}</span>
            </label>
          </li>
        ))}
      </ul>
    </>
  );
}

function ExpansionBoard({
  draft,
  active,
  selectedTeam,
  setSelectedTeam,
  search,
  setSearch,
}: {
  draft: Expansion;
  active: boolean;
  selectedTeam: string;
  setSelectedTeam: (team: string) => void;
  search: string;
  setSearch: (search: string) => void;
}) {
  const action = useOfficeAction(
    "expansion",
    "teams",
    "draft",
    "trade-validation",
  );
  const teams = useTeamNames();
  const existing = teams.data?.filter((team) => !team.isExpansion) ?? [];
  const losingTeams = new Set(draft.picks.map((pick) => pick.fromTeam));
  const [edits, setEdits] = useState<Record<string, Edit>>({});
  const unsaved = Object.keys(edits);
  const lastPick = draft.picks.at(-1);
  const current = draft.protectionsLockedAt && draft.onTheClock;
  const query = searchText(search);
  const pool = draft.available.filter(
    (player) =>
      searchText(`${player.name} ${player.team ?? ""}`).includes(query) ||
      searchText(player.slug.replaceAll("-", " ")).includes(query),
  );
  const protections = new Map(
    draft.protections.map(({ team, playerSlugs }) => [team, playerSlugs]),
  );
  const picks = { SEA: [], LVJ: [] } as Record<string, Expansion["picks"]>;
  for (const pick of draft.picks) picks[pick.toTeam]?.push(pick);
  const incomplete = existing
    .filter(({ abbreviation }) => protections.get(abbreviation)?.length !== 8)
    .map(({ abbreviation }) => abbreviation);
  const details =
    action.error instanceof ApiError ? action.error.details : null;
  const invalid =
    details &&
    typeof details === "object" &&
    "teams" in details &&
    Array.isArray(details.teams)
      ? details.teams.filter((team): team is string => typeof team === "string")
      : [];
  const status = draft.completedAt
    ? "Draft complete"
    : current
      ? `${current} on the clock`
      : draft.protectionsLockedAt
        ? "Awaiting coin toss"
        : "Recording protections";
  const searchField = useRef<HTMLInputElement>(null);
  const refocus = useRef(false);
  useEffect(() => {
    if (refocus.current && !searchField.current?.matches(":disabled")) {
      refocus.current = false;
      searchField.current?.focus();
    }
  });
  async function select(player: PlayerCard) {
    if (!active || !current || !player.team) return;
    if (
      await action.run(
        () => action.api.expansionPick(player.slug, current),
        sentence(`${current} selected ${player.name}`),
        {
          title: `${current} selects ${player.name}?`,
          detail: `${player.team} cannot lose another player in the expansion draft.`,
          label: "Confirm pick",
        },
      )
    ) {
      refocus.current = true;
      setSearch("");
    }
  }
  return (
    <>
      <div className="panel panel-pad cluster">
        <span className={`badge ${current ? "current" : ""}`}>{status}</span>
        {active && !draft.protectionsLockedAt && (
          <button
            type="button"
            className="action"
            disabled={
              action.busy ||
              !teams.data ||
              Boolean(teams.error) ||
              incomplete.length > 0 ||
              unsaved.length > 0
            }
            onClick={() =>
              void action.run(action.api.lockExpansion, "Protections locked.", {
                title: "Lock all protected players?",
                detail:
                  "The server checks the protected eight and the available pool for each existing team.",
                label: "Lock protections",
              })
            }
          >
            Lock protections
          </button>
        )}
        {active && !draft.firstTeam && (
          <button
            type="button"
            className="action primary"
            disabled={action.busy || !draft.protectionsLockedAt}
            onClick={() =>
              void action.run(action.api.coinToss, "First selection decided.", {
                title: "Run the expansion coin toss?",
                label: "Toss coin",
              })
            }
          >
            Toss coin
          </button>
        )}
        {active && lastPick && (
          <button
            type="button"
            className="action"
            disabled={action.busy}
            onClick={() =>
              void action.run(
                async () => {
                  try {
                    return await action.api.undoExpansionPick(lastPick.id);
                  } catch (error) {
                    action.refresh(["expansion"]);
                    throw error;
                  }
                },
                "Expansion pick undone.",
                {
                  title: `Undo pick ${String(lastPick.pickNumber)} · ${lastPick.playerName} to ${lastPick.toTeam}?`,
                  label: "Undo pick",
                },
              )
            }
          >
            Undo last pick
          </button>
        )}
        {active && !draft.protectionsLockedAt && unsaved.length > 0 && (
          <p role="status">
            Save or discard edits for {unsaved.join(", ")} before locking.
          </p>
        )}
      </div>
      {action.error && <ErrorPanel error={action.error} />}
      {active && !draft.protectionsLockedAt && !!incomplete.length && (
        <p className="text-muted">
          {incomplete.length}{" "}
          {incomplete.length === 1 ? "team still needs" : "teams still need"} to
          save eight protections.
        </p>
      )}
      {!!invalid.length && (
        <div
          className="cluster"
          role="group"
          aria-label="Teams that need protection changes"
        >
          {invalid.map((team) => (
            <button
              key={team}
              type="button"
              className="action"
              onClick={() => {
                setSelectedTeam(team);
              }}
            >
              Review {team} protections
            </button>
          ))}
        </div>
      )}
      <div className="expansion-layout">
        <Panel title="Protections">
          <div className="panel-pad grid gap-3">
            <TeamOptions teams={teams}>
              <label className="form-label">
                Existing team
                <select
                  className="field"
                  value={selectedTeam}
                  onChange={(event) => {
                    setSelectedTeam(event.target.value);
                  }}
                >
                  <option value="">Choose team</option>
                  {existing.map((team) => (
                    <option key={team.id} value={team.abbreviation}>
                      {team.abbreviation} ·{" "}
                      {protections.get(team.abbreviation)?.length ?? 0}/8 saved
                      {edits[team.abbreviation] && " · unsaved edits"}
                    </option>
                  ))}
                </select>
              </label>
            </TeamOptions>
            {selectedTeam ? (
              active && !draft.protectionsLockedAt ? (
                <ProtectionForm
                  key={selectedTeam}
                  team={selectedTeam}
                  saved={protections.get(selectedTeam) ?? []}
                  edit={edits[selectedTeam]}
                  update={(edit) => {
                    setEdits((old) =>
                      edit
                        ? { ...old, [selectedTeam]: edit }
                        : Object.fromEntries(
                            Object.entries(old).filter(
                              ([team]) => team !== selectedTeam,
                            ),
                          ),
                    );
                  }}
                />
              ) : (
                <LockedProtections
                  protection={draft.protections.find(
                    ({ team }) => team === selectedTeam,
                  )}
                />
              )
            ) : (
              <p className="text-muted">Review each team’s protected eight.</p>
            )}
          </div>
        </Panel>
        <Panel title="Available pool">
          <div className="panel-pad grid gap-3">
            <input
              ref={searchField}
              disabled={action.busy}
              className="field"
              type="search"
              data-office-search
              aria-label="Search available players"
              value={search}
              onChange={(event) => {
                setSearch(event.target.value);
              }}
              placeholder="Search name or team"
            />
            {!draft.protectionsLockedAt && (
              <p className="text-muted">
                Provisional pool. Saving protections removes players until the
                lists are locked.
              </p>
            )}
            {pool.length ? (
              <div className="office-scroll-list divide-y divide-line">
                {pool.map((player) => (
                  <button
                    type="button"
                    className="pool-player disabled:opacity-100!"
                    key={player.slug}
                    disabled={!active || !current || action.busy}
                    onClick={() => {
                      void select(player);
                    }}
                  >
                    <TeamChip abbr={player.team} size={20} />
                    <span>{player.name}</span>
                    <span className="ml-auto text-muted">
                      {player.salaryCost} cost
                    </span>
                  </button>
                ))}
              </div>
            ) : (
              <Empty>
                {draft.completedAt
                  ? "All expansion selections are complete."
                  : search
                    ? "No eligible players match your search."
                    : "No eligible players are available."}
              </Empty>
            )}
            {losingTeams.size > 0 && (
              <details>
                <summary className="min-h-11 py-2 text-muted">
                  {losingTeams.size}{" "}
                  {losingTeams.size === 1 ? "team has" : "teams have"} lost a
                  player
                </summary>
                <div className="cluster">
                  {[...losingTeams].map((abbr) => (
                    <TeamChip key={abbr} abbr={abbr} size={20} />
                  ))}
                </div>
              </details>
            )}
          </div>
        </Panel>
        <div className="expansion-picks">
          {["SEA", "LVJ"].map((abbr) => (
            <Panel
              title={abbr}
              key={abbr}
              className={current === abbr ? "border-accent" : ""}
            >
              <ol className="divide-y divide-line">
                {Array.from({ length: 12 }, (_, index) => {
                  const pick = picks[abbr]?.[index];
                  return (
                    <li
                      key={index}
                      className="flex min-h-9 items-center gap-2 px-2 py-1 text-xs"
                    >
                      <span className="text-muted">{index + 1}</span>
                      {pick ? pick.playerName : "–"}
                    </li>
                  );
                })}
              </ol>
            </Panel>
          ))}
        </div>
      </div>
    </>
  );
}

export function ExpansionPage() {
  const { api } = useOffice();
  const [selectedTeam, setSelectedTeam] = useState("");
  const [search, setSearch] = useState("");
  const query = useOfficeQuery("expansion", api.expansion, 5000, "expansion");
  const overview = useOverview();
  return (
    <>
      <PageTitle
        title="Expansion draft"
        detail="Protected rosters and the 24 alternating Seattle and Las Vegas selections."
      />
      <OfficeQueryView query={overview}>
        {({ status }) => (
          <OfficeQueryView query={query}>
            {(draft) => (
              <fieldset
                className="stack min-w-0"
                disabled={
                  query.refreshing ||
                  overview.refreshing ||
                  Boolean(query.error ?? overview.error)
                }
              >
                <ExpansionBoard
                  draft={draft}
                  active={
                    status.phase === "EXPANSION_DRAFT" &&
                    status.seasonYear === draft.seasonYear
                  }
                  selectedTeam={selectedTeam}
                  setSelectedTeam={setSelectedTeam}
                  search={search}
                  setSearch={setSearch}
                />
              </fieldset>
            )}
          </OfficeQueryView>
        )}
      </OfficeQueryView>
    </>
  );
}
