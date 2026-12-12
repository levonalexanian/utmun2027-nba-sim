import { useEffect, useRef, useState } from "react";
import { useSearchParams } from "react-router";
import type { OfficeApi } from "../api/client";
import { isRecord } from "../api/transport";
import {
  maxOffset,
  parseInteger,
  withFilters,
  withPageFilter,
} from "../public/data";
import { auditKinds, type Audit, type SnapshotPreview } from "../api/types";
import { missing, words } from "../ui/format";
import { OfficeQueryView } from "./query-view";
import {
  DataTable,
  Empty,
  ErrorPanel,
  PageTitle,
  Panel,
  ScrollRegion,
} from "../ui/ui";
import { OfficeTeamSelect, submitAsync } from "./fields";
import {
  ActorNote,
  actorNoteTooLong,
  asError,
  useOfficeAction,
  useOfficeQuery,
} from "./context";

function time(createdAt: string) {
  const parsed = new Date(createdAt);
  return Number.isNaN(parsed.valueOf())
    ? missing
    : parsed.toLocaleString(undefined, {
        month: "short",
        day: "numeric",
        hour: "numeric",
        minute: "2-digit",
      });
}

function fieldLabel(key: string) {
  return words(
    key.replace(/([a-z0-9])([A-Z])/g, "$1 $2").replaceAll(".", " · "),
  );
}

interface FieldChange {
  field: string;
  before: unknown;
  after: unknown;
}

function record(value: unknown): Record<string, unknown> | undefined {
  return isRecord(value) ? value : undefined;
}

function collection(rows: unknown[], identity: string) {
  const entries = new Map<string, unknown>();
  for (const row of rows) {
    const id = record(row)?.[identity];
    if (
      (typeof id !== "string" && typeof id !== "number") ||
      entries.has(String(id))
    )
      return undefined;
    entries.set(String(id), row);
  }
  return Object.fromEntries(entries);
}

function auditChanges(
  before: unknown,
  after: unknown,
  field = "",
): FieldChange[] {
  if (before === after) return [];
  const path = (key: string) => (field ? `${field}.${key}` : key);
  if (Array.isArray(before) && Array.isArray(after)) {
    for (const identity of [
      "playerSlug",
      "slug",
      "pickId",
      "id",
      "team",
      "role",
    ]) {
      const previous = collection(before, identity);
      const next = collection(after, identity);
      if (previous && next) return auditChanges(previous, next, field);
    }
    return Array.from(
      { length: Math.max(before.length, after.length) },
      (_, index) =>
        auditChanges(before[index], after[index], path(String(index + 1))),
    ).flat();
  }
  const previous = record(before);
  const next = record(after);
  if (previous && next) {
    return [
      ...new Set([...Object.keys(previous), ...Object.keys(next)]),
    ].flatMap((key) =>
      auditChanges(
        Object.hasOwn(previous, key) ? previous[key] : undefined,
        Object.hasOwn(next, key) ? next[key] : undefined,
        path(key),
      ),
    );
  }
  return [{ field: field || "Value", before, after }];
}

function AuditValue({ value }: { value: unknown }) {
  if (value == null) return missing;
  if (typeof value === "boolean") return value ? "Yes" : "No";
  if (Array.isArray(value))
    return value.length ? (
      <details>
        <summary>
          {value.length} {value.length === 1 ? "item" : "items"}
        </summary>
        <ScrollRegion className="audit-items" label="Recorded items">
          <ol className="list-decimal">
            {value.map((item: unknown, index) => (
              <li key={index}>
                <AuditValue value={item} />
              </li>
            ))}
          </ol>
        </ScrollRegion>
      </details>
    ) : (
      "None"
    );
  const fields = record(value);
  if (fields)
    return (
      <dl>
        {Object.entries(fields).map(([key, entry]) => (
          <div key={key}>
            <dt>{fieldLabel(key)}</dt>
            <dd>
              <AuditValue value={entry} />
            </dd>
          </div>
        ))}
      </dl>
    );
  if (typeof value === "number") return String(value);
  return typeof value === "string" ? value : missing;
}

function AuditDiff({ before, after }: { before: unknown; after: unknown }) {
  const changes = auditChanges(before, after);
  return changes.length ? (
    <table className="audit-diff">
      <caption className="sr-only">Audit field changes</caption>
      <thead>
        <tr>
          <th scope="col">Field</th>
          <th scope="col">Before</th>
          <th scope="col">After</th>
        </tr>
      </thead>
      <tbody>
        {changes.map((change) => (
          <tr key={change.field}>
            <th scope="row">{fieldLabel(change.field)}</th>
            <td>
              <AuditValue value={change.before} />
            </td>
            <td>
              <AuditValue value={change.after} />
            </td>
          </tr>
        ))}
      </tbody>
    </table>
  ) : (
    <p className="mb-2 text-muted">No field changes recorded.</p>
  );
}

function subject(entry: Audit) {
  return [
    `#${String(entry.id)}`,
    ...entry.teams,
    entry.playerSlug,
    entry.revertsId && `Reverts #${String(entry.revertsId)}`,
    entry.rolledBackById && `Rolled back by #${String(entry.rolledBackById)}`,
  ]
    .filter(Boolean)
    .join(" · ");
}

function EntryDetails({
  entry,
  impact = false,
}: {
  entry: Audit;
  impact?: boolean;
}) {
  const [open, setOpen] = useState(false);
  return (
    <details
      className="audit-details"
      onToggle={(event) => {
        setOpen(event.currentTarget.open);
      }}
    >
      <summary>
        <span className="font-semibold">{subject(entry)}</span>
        {impact && ` · ${time(entry.createdAt)} · ${words(entry.kind)}`}
        <span className="audit-summary">{entry.summary}</span>
      </summary>
      {open && <AuditDiff before={entry.before} after={entry.after} />}
    </details>
  );
}

export function AuditRows<T extends Audit>({
  entries,
  actions,
}: {
  entries: T[];
  actions?: (entry: T) => React.ReactNode;
}) {
  return entries.length ? (
    <DataTable
      caption="League Office changes"
      rows={entries}
      rowKey={(entry) => entry.id}
      columns={[
        {
          id: "time",
          label: "Time",
          cell: (entry) => (
            <time dateTime={entry.createdAt}>{time(entry.createdAt)}</time>
          ),
        },
        {
          id: "kind",
          label: "Action",
          cell: (entry) => <span className="badge">{words(entry.kind)}</span>,
        },
        {
          id: "summary",
          label: "Summary",
          rowHeader: true,
          cell: (entry) => <EntryDetails entry={entry} />,
        },
        {
          id: "note",
          label: "Actor note",
          cell: (entry) => (
            <div className="audit-note">{entry.actorNote ?? missing}</div>
          ),
        },
        ...(actions
          ? [{ id: "recovery", label: "Recovery", cell: actions }]
          : []),
      ]}
    />
  ) : (
    <Empty>Audit entries appear after the first League Office action.</Empty>
  );
}

const kinds = [...auditKinds].sort();
const pageSize = 30;

async function readImpact(api: OfficeApi, id: number, signal?: AbortSignal) {
  const preview = await api.snapshot(id, signal);
  signal?.throwIfAborted();
  if (!preview.snapshot.recoverable)
    throw new Error("This checkpoint is unavailable.");
  if (!Number.isSafeInteger(preview.revision) || preview.nextOffset !== null)
    throw new Error("The complete rollback impact is unavailable.");
  return preview;
}

function ImpactList({ label, entries }: { label: string; entries: Audit[] }) {
  return (
    <div>
      <p className="font-semibold">
        {label} · {entries.length}
      </p>
      {!!entries.length && (
        <ul aria-label={label} className="divide-y divide-line">
          {entries.map((entry) => (
            <li key={entry.id}>
              <EntryDetails entry={entry} impact />
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}

function impactIds(preview: SnapshotPreview) {
  return JSON.stringify([
    preview.revision,
    preview.affectedEntries.map(({ id }) => id),
    preview.reactivatedEntries.map(({ id }) => id),
  ]);
}

export function AuditPage() {
  const [params, setParams] = useSearchParams();
  const team = params.get("team") ?? "";
  const requestedKind = params.get("kind") ?? "";
  const kind = kinds.find((item) => item === requestedKind) ?? "";
  const offset = parseInteger(params.get("offset"), 0, maxOffset) ?? 0;
  const [actorNote, setActorNote] = useState("");
  const [reason, setReason] = useState("");
  const [previewError, setPreviewError] = useState<Error>();
  const [previewing, setPreviewing] = useState<number>();
  const request = useRef<AbortController>(null);
  const drafts = useRef(
    new Map<number, { reason: string; actorNote?: string }>(),
  );
  const action = useOfficeAction();
  const key = `audit:${team}:${kind}:${String(offset)}`;
  const query = useOfficeQuery(
    key,
    (signal) =>
      action.api.audit({ team, kind, offset, limit: pageSize }, signal),
    15_000,
    "audit",
  );
  const results = useRef<HTMLDivElement>(null);
  const paging = useRef(false);
  useEffect(() => {
    if (paging.current && (query.data || query.error)) {
      paging.current = false;
      results.current?.focus();
    }
  }, [query.data, query.error]);
  const [previewKey, setPreviewKey] = useState(key);
  if (previewKey !== key) {
    setPreviewKey(key);
    setPreviewing(undefined);
    setPreviewError(undefined);
  }
  useEffect(
    () => () => {
      request.current?.abort();
    },
    [key],
  );
  useEffect(() => {
    window.addEventListener("focus", query.retry);
    return () => {
      window.removeEventListener("focus", query.retry);
    };
  }, [query.retry]);

  function change(key: string, value: string | number) {
    paging.current = key === "offset";
    setParams(withPageFilter(params, key, value));
  }

  async function rollback(id: number, origin: HTMLButtonElement) {
    request.current?.abort();
    const controller = new AbortController();
    request.current = controller;
    const signal = AbortSignal.any([
      controller.signal,
      AbortSignal.timeout(30_000),
    ]);
    setPreviewError(undefined);
    setPreviewing(id);
    try {
      const preview = await readImpact(action.api, id, signal);
      setPreviewing(undefined);
      if (document.activeElement === document.body) origin.focus();
      const approval = await action.confirm({
        title: "Roll back to this snapshot?",
        phrase: "ROLLBACK",
        label: "Roll back",
        danger: true,
        signal: controller.signal,
        reason: {
          label: "Rollback reason",
          initial: drafts.current.get(id)?.reason,
        },
        actorNote: drafts.current.get(id)?.actorNote ?? "",
        detail: `${subject(preview.snapshot)} · ${preview.snapshot.summary}`,
        content: (
          <ScrollRegion
            label="Rollback impact"
            className="office-scroll-list grid gap-3"
          >
            <ImpactList
              label="Changes to discard"
              entries={preview.affectedEntries}
            />
            <ImpactList
              label="Changes to reactivate"
              entries={preview.reactivatedEntries}
            />
          </ScrollRegion>
        ),
      });
      if (!approval.approved || controller.signal.aborted) {
        drafts.current.delete(id);
        return;
      }
      drafts.current.set(id, approval);
      await action.run(
        async () => {
          const current = await readImpact(
            action.api,
            id,
            AbortSignal.timeout(30_000),
          );
          if (impactIds(current) !== impactIds(preview))
            throw new Error(
              "The rollback impact changed. Open the preview again to review the changes.",
            );
          const result = await action.api.rollback(
            id,
            "ROLLBACK",
            approval.reason,
            preview.revision,
            approval.actorNote,
          );
          drafts.current.delete(id);
          action.simulation.dismiss();
          return result;
        },
        "Snapshot restored.",
        undefined,
        "all",
      );
    } catch (cause) {
      if (!controller.signal.aborted) setPreviewError(asError(cause));
    } finally {
      if (request.current === controller) setPreviewing(undefined);
    }
  }
  return (
    <>
      <PageTitle
        title="Audit log"
        detail="Inspect League Office actions and restore a recovery snapshot."
      />
      <div className="panel panel-pad flex flex-wrap items-end gap-3">
        <OfficeTeamSelect
          value={team}
          onChange={(value) => {
            change("team", value);
          }}
        />
        <label className="form-label">
          Action type
          <select
            className="field"
            value={kind}
            onChange={(event) => {
              change("kind", event.target.value);
            }}
          >
            <option value="">All actions</option>
            {kinds.map((value) => (
              <option key={value} value={value}>
                {words(value)}
              </option>
            ))}
          </select>
        </label>
      </div>
      {action.error && <ErrorPanel error={action.error} />}
      {previewError && <ErrorPanel error={previewError} />}
      <div
        ref={results}
        className="min-w-0"
        role="region"
        aria-label={`Audit results starting at entry ${String(offset + 1)}`}
        tabIndex={-1}
      >
        <Panel title="Changes">
          <OfficeQueryView query={query}>
            {({ entries, latestId, nextOffset }) => (
              <>
                {!entries.length && (offset || team || kind) ? (
                  <Empty>
                    {offset
                      ? "There are no entries on this page."
                      : "No entries match these filters."}
                    {(team || kind) && (
                      <button
                        className="action ml-3"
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
                  </Empty>
                ) : (
                  <AuditRows
                    entries={entries}
                    actions={(entry) => {
                      if (!entry.hasSnapshot || query.error || query.refreshing)
                        return missing;
                      if (!entry.recoverable || !Number.isSafeInteger(latestId))
                        return "Unavailable";
                      if (entry.id === latestId)
                        return (
                          <button
                            className="action"
                            type="button"
                            disabled={action.busy}
                            aria-label={`Undo change #${String(entry.id)}`}
                            onClick={() =>
                              void action.undo(entry.id, {
                                title: "Undo the latest change?",
                                detail: `${subject(entry)} · ${entry.summary}`,
                                label: "Undo",
                              })
                            }
                          >
                            Undo
                          </button>
                        );
                      return (
                        <button
                          className="action danger"
                          type="button"
                          disabled={action.busy}
                          aria-label={`Roll back to here · #${String(entry.id)}`}
                          aria-busy={previewing === entry.id}
                          onClick={(event) =>
                            void rollback(entry.id, event.currentTarget)
                          }
                        >
                          {previewing === entry.id
                            ? "Loading preview…"
                            : "Roll back to here"}
                        </button>
                      );
                    }}
                  />
                )}
                {(offset > 0 || nextOffset !== null) && (
                  <div className="cluster panel-pad">
                    {offset > 0 && !entries.length && (
                      <button
                        className="action"
                        type="button"
                        onClick={() => {
                          change("offset", 0);
                        }}
                      >
                        First page
                      </button>
                    )}
                    <button
                      className="action"
                      type="button"
                      disabled={!offset}
                      onClick={() => {
                        change("offset", Math.max(0, offset - pageSize));
                      }}
                    >
                      Previous entries
                    </button>
                    <button
                      className="action"
                      type="button"
                      disabled={
                        nextOffset === null ||
                        nextOffset <= offset ||
                        nextOffset > maxOffset
                      }
                      onClick={() => {
                        change("offset", nextOffset ?? 0);
                      }}
                    >
                      Next entries
                    </button>
                  </div>
                )}
              </>
            )}
          </OfficeQueryView>
        </Panel>
      </div>
      <Panel title="Manual snapshot">
        <form
          className="panel-pad flex flex-wrap items-end gap-3"
          onSubmit={submitAsync(async (event) => {
            event.preventDefault();
            if (actorNoteTooLong(actorNote)) return;
            if (
              await action.run(
                () => action.api.saveSnapshot(reason.trim(), actorNote),
                "Snapshot saved.",
              )
            ) {
              setReason("");
              setActorNote("");
            }
          })}
        >
          <label className="form-label min-w-56">
            Reason
            <input
              className="field"
              required
              disabled={action.busy}
              value={reason}
              onChange={(event) => {
                setReason(event.target.value);
              }}
            />
          </label>
          <fieldset disabled={action.busy}>
            <ActorNote value={actorNote} change={setActorNote} />
          </fieldset>
          <button
            className="action"
            type="submit"
            disabled={
              action.busy || !reason.trim() || actorNoteTooLong(actorNote)
            }
          >
            Save snapshot
          </button>
        </form>
      </Panel>
    </>
  );
}
