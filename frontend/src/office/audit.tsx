import { useState } from "react";
import { useSearchParams } from "react-router";
import type { OfficeApi } from "../api/client";
import type { Audit } from "../api/types";
import { missing, words } from "../ui/format";
import { OfficeQueryView } from "./query-view";
import { DataTable, Empty, ErrorPanel, PageTitle, Panel } from "../ui/ui";
import { OfficeTeamSelect } from "./fields";
import { useOfficeAction, useOfficeQuery } from "./context";

function time(createdAt: string) {
  const parsed = new Date(createdAt);
  return Number.isNaN(parsed.valueOf()) ? missing : parsed.toLocaleString(undefined, { month: "short", day: "numeric", hour: "numeric", minute: "2-digit" });
}

function fieldLabel(key: string) {
  return words(key.replace(/([a-z0-9])([A-Z])/g, "$1 $2").replaceAll(".", " · "));
}

type FieldChange = { field: string; before: unknown; after: unknown };

function record(value: unknown): Record<string, unknown> | undefined {
  return value !== null && typeof value === "object" && !Array.isArray(value) ? value as Record<string, unknown> : undefined;
}

function collection(rows: unknown[], identity: string) {
  const entries = new Map<string, unknown>();
  for (const row of rows) {
    const id = record(row)?.[identity];
    if ((typeof id !== "string" && typeof id !== "number") || entries.has(String(id))) return undefined;
    entries.set(String(id), row);
  }
  return Object.fromEntries(entries);
}

function auditChanges(before: unknown, after: unknown, field = ""): FieldChange[] {
  if (before === after) return [];
  const path = (key: string) => field ? `${field}.${key}` : key;
  if (Array.isArray(before) && Array.isArray(after)) {
    for (const identity of ["playerSlug", "slug", "pickId", "id", "team", "role"]) {
      const previous = collection(before, identity);
      const next = collection(after, identity);
      if (previous && next) return auditChanges(previous, next, field);
    }
    return Array.from({ length: Math.max(before.length, after.length) }, (_, index) =>
      auditChanges(before[index], after[index], path(String(index + 1)))).flat();
  }
  const previous = record(before);
  const next = record(after);
  if (previous && next) {
    return [...new Set([...Object.keys(previous), ...Object.keys(next)])].flatMap((key) =>
      auditChanges(Object.hasOwn(previous, key) ? previous[key] : undefined, Object.hasOwn(next, key) ? next[key] : undefined, path(key)));
  }
  return [{ field: field || "Value", before, after }];
}

function AuditValue({ value }: { value: unknown }) {
  if (value == null) return missing;
  if (typeof value === "boolean") return value ? "Yes" : "No";
  if (Array.isArray(value)) return value.length ? <details>
    <summary>{value.length} {value.length === 1 ? "item" : "items"}</summary>
    <ol className="audit-items">{value.map((item, index) => <li key={index}><AuditValue value={item} /></li>)}</ol>
  </details> : "None";
  if (typeof value === "object") return <dl>{Object.entries(value).map(([key, value]) =>
    <div key={key}><dt>{fieldLabel(key)}</dt><dd><AuditValue value={value} /></dd></div>)}</dl>;
  return String(value);
}

function AuditDiff({ before, after }: { before: unknown; after: unknown }) {
  const changes = auditChanges(before, after);
  return changes.length ? <table className="audit-diff">
    <caption className="sr-only">Audit field changes</caption>
    <thead><tr><th scope="col">Field</th><th scope="col">Before</th><th scope="col">After</th></tr></thead>
    <tbody>{changes.map((change) => <tr key={change.field}>
      <th scope="row">{fieldLabel(change.field)}</th><td><AuditValue value={change.before} /></td><td><AuditValue value={change.after} /></td>
    </tr>)}</tbody>
  </table> : <p className="mb-2 text-muted">No field changes recorded.</p>;
}

export function AuditRows({ entries, actions }: { entries: Audit[]; actions?: (entry: Audit) => React.ReactNode }) {
  return entries.length ? <DataTable caption="League Office changes" rows={entries} rowKey={(entry) => entry.id} columns={[
    { id: "time", label: "Time", cell: (entry) => <time dateTime={entry.createdAt}>{time(entry.createdAt)}</time> },
    { id: "kind", label: "Action", cell: (entry) => <span className="badge">{words(entry.kind)}</span> },
    { id: "summary", label: "Summary", cell: (entry) => <details className="audit-details">
      <summary>{entry.summary}{entry.rolledBackById !== null && " · Rolled back"}</summary>
      <AuditDiff before={entry.before} after={entry.after} />
    </details> },
    { id: "note", label: "Actor note", cell: (entry) => entry.actorNote ?? missing },
    ...(actions ? [{ id: "recovery", label: "Recovery", cell: actions }] : []),
  ]} /> : <Empty>Audit entries appear after the first League Office action.</Empty>;
}

const kinds = [
  "TRADE_APPROVED", "TRADE_PENDING", "TRADE_REJECTED", "TRADE_REVERTED",
  "FREE_AGENT_SIGNED", "FREE_AGENT_LISTED", "FREE_AGENT_BID", "FREE_AGENT_CLOSED", "PLAYER_RELEASED",
  "DRAFT_SELECTION", "DRAFT_PICK_RESOLVED", "DRAFT_PICK_PASSED", "DRAFT_RESET", "DRAFT_LOTTERY",
  "EXPANSION_SELECTION", "ROSTER_EDIT", "CONTRACT_EDIT", "TACTICS_EDIT", "STAFF_EDIT",
  "SETTINGS_EDIT", "PHASE_CHANGE", "POSTSEASON_REVEAL", "SNAPSHOT_CREATED", "SIM_RUN",
  "INJURY_EDIT", "POPULARITY_EDIT", "ROLLBACK",
].sort();

function readOffset(raw: string | null) {
  const offset = raw && /^\d+$/.test(raw) ? Number(raw) : 0;
  return offset <= 100_000 ? offset : 0;
}

type SnapshotImpact = {
  snapshot: Audit & { recoverable: boolean };
  affectedEntries: Audit[];
  reactivatedEntries: Audit[];
  nextOffset: number | null;
};

async function readImpact(api: OfficeApi, id: number, signal?: AbortSignal) {
  const preview = await api.snapshot(id, signal) as SnapshotImpact;
  if (preview.snapshot.recoverable !== true) throw new Error("This checkpoint is unavailable.");
  if (preview.nextOffset !== null) throw new Error("The complete rollback impact is unavailable.");
  return preview;
}

async function latestUndoable(api: OfficeApi, signal: AbortSignal) {
  let offset = 0;
  for (;;) {
    const page = await api.audit({ limit: 100, offset }, signal);
    const latest = page.entries.find((entry) => entry.rolledBackById === null && entry.kind !== "SNAPSHOT_CREATED");
    if (latest) {
      if (!latest.hasSnapshot) return null;
      const point = await api.snapshot(latest.id, signal) as SnapshotImpact;
      return point.snapshot.recoverable ? latest.id : null;
    }
    if (page.nextOffset === null || page.nextOffset > 100_000) return null;
    offset = page.nextOffset;
  }
}

function ImpactList({ label, entries }: { label: string; entries: Audit[] }) {
  return <div>
    <p className="font-semibold">{label} · {entries.length}</p>
    {!!entries.length && <ul className="ml-5 list-disc">{entries.map((entry) => <li key={entry.id}>{entry.summary}</li>)}</ul>}
  </div>;
}

function impactIds(preview: SnapshotImpact) {
  return JSON.stringify([preview.affectedEntries.map(({ id }) => id), preview.reactivatedEntries.map(({ id }) => id)]);
}

export function AuditPage() {
  const [params, setParams] = useSearchParams();
  const team = params.get("team") ?? "";
  const requestedKind = params.get("kind") ?? "";
  const kind = kinds.includes(requestedKind) ? requestedKind : "";
  const offset = readOffset(params.get("offset"));
  const [reason, setReason] = useState("");
  const action = useOfficeAction();
  const query = useOfficeQuery(`audit:${team}:${kind}:${offset}`, (signal) => action.api.audit({ team, kind, offset, limit: 30 }, signal), 0, "audit");
  const latest = useOfficeQuery("audit-latest", (signal) => latestUndoable(action.api, signal), 0, "audit");
  const latestId = latest.error || latest.refreshing ? null : latest.data;

  function change(key: string, value: string | number) {
    const next = new URLSearchParams(params);
    if (key !== "offset") next.delete("offset");
    if (value) next.set(key, String(value)); else next.delete(key);
    setParams(next);
  }

  async function rollback(id: number) {
    const preview = await action.perform(() => readImpact(action.api, id));
    if (!preview) return;
    await action.run(async ({ reason }) => {
      const current = await readImpact(action.api, id);
      if (impactIds(current) !== impactIds(preview)) throw new Error("The rollback impact changed. Open the preview again to review the changes.");
      return action.api.rollback(id, "ROLLBACK", reason);
    }, "Snapshot restored.", {
      title: "Roll back to this snapshot?", phrase: "ROLLBACK", label: "Roll back", danger: true,
      reason: { label: "Rollback reason" },
      detail: preview.snapshot.summary,
      content: <div className="office-scroll-list grid gap-3">
        <ImpactList label="Changes to discard" entries={preview.affectedEntries} />
        <ImpactList label="Changes to reactivate" entries={preview.reactivatedEntries} />
      </div>,
    }, "all");
  }
  return <>
    <PageTitle title="Audit log" detail="Inspect League Office actions and restore a recovery snapshot." />
    <div className="panel panel-pad flex flex-wrap items-end gap-3">
      <OfficeTeamSelect value={team} onChange={(value) => change("team", value)} />
      <label className="form-label">Action type<select className="field" value={kind} onChange={(event) => change("kind", event.target.value)}>
        <option value="">All actions</option>{kinds.map((value) => <option key={value} value={value}>{words(value)}</option>)}
      </select></label>
    </div>
    {action.error && <ErrorPanel error={action.error} />}
    {latest.error && <ErrorPanel error={latest.error} retry={latest.retry} />}
    <Panel title="Changes">
      <OfficeQueryView query={query}>{({ entries, nextOffset }) => <>
        <AuditRows entries={entries} actions={(entry) => query.error || query.refreshing || latest.refreshing ? missing : entry.rolledBackById === null && entry.hasSnapshot && entry.id === latestId ?
          <button className="action" type="button" disabled={action.busy} onClick={() => void action.undo(entry.id, {
            title: "Undo the latest change?", detail: entry.summary, label: "Undo",
          })}>Undo</button> : entry.hasSnapshot && entry.rolledBackById === null ?
          <button className="action danger" type="button" disabled={action.busy} onClick={() => void rollback(entry.id)}>Roll back to here</button> : missing} />
        {(offset > 0 || nextOffset !== null) && <div className="cluster panel-pad">
          {offset > 0 && !entries.length && <button className="action" type="button" onClick={() => change("offset", 0)}>First page</button>}
          <button className="action" type="button" disabled={!offset} onClick={() => change("offset", Math.max(0, offset - 30))}>Previous entries</button>
          <button className="action" type="button" disabled={nextOffset === null} onClick={() => change("offset", nextOffset ?? 0)}>Next entries</button>
        </div>}
      </>}</OfficeQueryView>
    </Panel>
    <Panel title="Manual snapshot"><form className="panel-pad flex flex-wrap items-end gap-3" onSubmit={async (event) => {
      event.preventDefault();
      if (await action.run(() => action.api.saveSnapshot(reason.trim()), "Snapshot saved.")) setReason("");
    }}>
      <label className="form-label min-w-56">Reason<input className="field" required disabled={action.busy} value={reason} onChange={(event) => setReason(event.target.value)} /></label>
      <button className="action" type="submit" disabled={action.busy || !reason.trim()}>Save snapshot</button>
    </form></Panel>
  </>;
}
