import { createContext, useContext, useEffect, useEffectEvent, useRef, useState, type ReactNode } from "react";
import type { OfficeApi } from "../api/client";
import { ApiError } from "../api/transport";
import type { SimulationJob, Write } from "../api/types";
import { useQuery } from "../api/use-query";
import { useLeagueStatus } from "../ui/status";
import { ErrorPanel } from "../ui/ui";
import { readSession, writeSession } from "./session-storage";

export type Confirmation = {
  title: string;
  detail?: string;
  content?: ReactNode;
  label?: string;
  phrase?: string;
  danger?: boolean;
  reason?: { label: string; initial?: string };
};
type Approval = { approved: true; reason: string };
type ConfirmationResult = Approval | { approved: false };
type Resource = "overview" | "audit" | "settings" | "popularity" | "teams" | "contracts" | "trades" |
  "trade-validation" | "expansion" | "draft" | "free-agency" | "playoffs" | "simulation";
type Changes = Resource[] | "all";
type Toast = { id: number; undoable: boolean; message: string; origin: HTMLElement | null };
type Receipt = { id: number; job?: SimulationJob };
const jobStorage = "league-office-simulation-job";

type OfficeContextValue = {
  api: OfficeApi;
  receipt?: Receipt;
  track: (job: SimulationJob) => void;
  simulation: {
    job?: SimulationJob;
    result?: SimulationJob;
    missing: boolean;
    error?: Error;
    retry: () => void;
    dismiss: () => void;
  };
  confirm: (confirmation: Confirmation) => Promise<ConfirmationResult>;
  perform: <T>(action: () => Promise<T>) => Promise<T | undefined>;
  busy: boolean;
  versions: Partial<Record<Resource | "all", number>>;
  refresh: (changes: Changes) => void;
  changed: (result: Pick<Write<unknown>, "auditId" | "undoable">, message: string, changes: Changes, origin: HTMLElement | null) => void;
  invalidateUndo: () => void;
};
const Context = createContext<OfficeContextValue | null>(null);

export function useOffice() {
  const value = useContext(Context);
  if (!value) throw new Error("League Office is unavailable.");
  return value;
}

const focusTarget = () => document.activeElement instanceof HTMLElement ? document.activeElement : null;

export function OfficeProvider({ api, header, children }: { api: OfficeApi; header: ReactNode; children: ReactNode }) {
  const [receipt, setReceipt] = useState<Receipt | undefined>(() => {
    const id = Number(readSession(jobStorage));
    return Number.isSafeInteger(id) && id > 0 ? { id } : undefined;
  });
  const [simulationResult, setSimulationResult] = useState<SimulationJob>();
  const [simulationMissing, setSimulationMissing] = useState(false);
  const jobQuery = useQuery(`office-job:${receipt?.id}`, (signal) =>
    receipt ? api.job(receipt.id, signal) : Promise.resolve(null), receipt ? 1000 : 0);
  const job = jobQuery.data ?? receipt?.job;
  const [versions, setVersions] = useState<OfficeContextValue["versions"]>({});
  const [pending, setPending] = useState<Confirmation>();
  const [typed, setTyped] = useState("");
  const [reason, setReason] = useState("");
  const [toast, setToast] = useState<Toast>();
  const [toastError, setToastError] = useState<Error>();
  const [toastFocused, setToastFocused] = useState(false);
  const [busy, setBusy] = useState(false);
  const running = useRef(false);
  const resolver = useRef<(result: ConfirmationResult) => void>(null);
  const dialog = useRef<HTMLDialogElement>(null);
  const cancel = useRef<HTMLButtonElement>(null);
  const { refresh: refreshStatus } = useLeagueStatus();

  function track(job: SimulationJob) {
    setSimulationResult(undefined);
    setSimulationMissing(false);
    setReceipt({ id: job.id, job });
    writeSession(jobStorage, String(job.id));
  }
  function dismissSimulation() {
    setSimulationResult(undefined);
    setSimulationMissing(false);
  }
  function refresh(changes: Changes) {
    if (changes === "all") dismissSimulation();
    const resources = changes === "all" ? ["all" as const] : new Set<Resource>(["overview", "audit", ...changes]);
    setVersions((current) => {
      const next = { ...current };
      for (const resource of resources) next[resource] = (current[resource] ?? 0) + 1;
      return next;
    });
    refreshStatus();
  }
  function confirm(options: Confirmation): Promise<ConfirmationResult> {
    if (resolver.current || running.current) return Promise.resolve({ approved: false });
    return new Promise((resolve) => {
      resolver.current = resolve;
      setTyped("");
      setReason(options.reason?.initial ?? "");
      setPending(options);
    });
  }
  function finish(approved: boolean) {
    dialog.current?.close();
    resolver.current?.(approved ? { approved, reason: reason.trim() } : { approved });
    resolver.current = null;
    setPending(undefined);
  }
  function changed(result: Pick<Write<unknown>, "auditId" | "undoable">, message: string, changes: Changes, origin: HTMLElement | null) {
    refresh(changes);
    setToastError(undefined);
    setToast({ id: result.auditId, undoable: result.undoable, message, origin });
  }
  async function perform<T>(action: () => Promise<T>) {
    if (running.current || resolver.current) return undefined;
    running.current = true;
    setBusy(true);
    try {
      return await action();
    } finally {
      running.current = false;
      setBusy(false);
    }
  }
  function invalidateUndo() {
    setToast((current) => current && { ...current, undoable: false });
    refresh([]);
  }
  function restoreFocus(origin: HTMLElement | null) {
    if (origin?.isConnected) origin.focus();
    if (document.activeElement !== origin || !origin?.isConnected) document.getElementById("office-main")?.focus();
  }
  function dismiss() {
    if (toastFocused) restoreFocus(toast?.origin ?? null);
    setToastFocused(false);
    setToast(undefined);
  }
  async function undo() {
    if (!toast || receipt) return;
    try {
      await perform(async () => {
        const result = await api.undo(toast.id);
        if (toastFocused) restoreFocus(toast.origin);
        setToastFocused(false);
        changed({ ...result, undoable: false }, "Change undone.", "all", toast.origin);
      });
    } catch (cause) {
      if (isUndoConflict(cause)) {
        if (toastFocused) restoreFocus(toast.origin);
        setToastFocused(false);
        invalidateUndo();
      }
      setToastError(asError(cause));
    }
  }

  const settleSimulation = useEffectEvent((result?: SimulationJob) => {
    setReceipt(undefined);
    writeSession(jobStorage, null);
    setSimulationResult(result);
    setSimulationMissing(!result);
    const changes: Changes = ["simulation", "playoffs", "teams", "trade-validation"];
    if (result?.auditId != null && (!toast || toast.id < result.auditId)) {
      changed({ auditId: result.auditId, undoable: true },
        result.status === "COMPLETED" ? "Simulation completed." : "Simulation stopped. Committed games are kept.", changes, null);
    } else {
      refresh(changes);
    }
  });
  useEffect(() => {
    if (!receipt) return;
    if (jobQuery.error instanceof ApiError && jobQuery.error.status === 404) settleSimulation();
    else if (job && job.status !== "RUNNING") settleSimulation(job);
  }, [job, jobQuery.error, receipt]);

  useEffect(() => () => {
    resolver.current?.({ approved: false });
    resolver.current = null;
  }, []);
  useEffect(() => {
    if (pending && !dialog.current?.open) {
      dialog.current?.showModal();
      cancel.current?.focus();
    }
  }, [pending]);
  useEffect(() => {
    if (!toast || toastError || busy || toastFocused) return;
    const timeout = setTimeout(() => setToast(undefined), 10_000);
    return () => clearTimeout(timeout);
  }, [toast, toastError, busy, toastFocused]);

  const simulation = {
    job, result: simulationResult, missing: simulationMissing, error: jobQuery.error,
    retry: jobQuery.retry, dismiss: dismissSimulation,
  };
  const reasonTooLong = new TextEncoder().encode(reason.trim()).length > 1000;
  return <Context.Provider value={{ api, receipt, track, simulation, confirm, perform, busy, versions, refresh, changed, invalidateUndo }}>
    <div className="office-top">
      {header}
      {toast && <div className="office-toast" onFocus={() => setToastFocused(true)} onBlur={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget)) setToastFocused(false);
      }}>
        <div>
          <p role="status">{toast.message}</p>
          {toastError && <div className="mt-2"><ErrorPanel error={toastError} /></div>}
        </div>
        <div className="cluster">
          {toast.undoable && <button className="action primary" type="button" onClick={undo} aria-disabled={busy || Boolean(pending) || Boolean(receipt)}>Undo</button>}
          <button className="action" type="button" onClick={dismiss}>Dismiss</button>
        </div>
      </div>}
    </div>
    {children}
    <dialog ref={dialog} className="panel panel-pad" aria-labelledby="confirm-title" aria-describedby={pending?.detail ? "confirm-detail" : undefined}
      onCancel={(event) => { event.preventDefault(); finish(false); }}>
      {pending && <form className="stack" onSubmit={(event) => {
        event.preventDefault();
        if ((!pending.phrase || typed === pending.phrase) && (!pending.reason || (reason.trim() && !reasonTooLong))) finish(true);
      }}>
        <div className="grid gap-3">
          <h2 id="confirm-title" className="text-[32px]">{pending.title}</h2>
          {pending.detail && <p id="confirm-detail" className="text-muted">{pending.detail}</p>}
          {pending.content && <div className="text-muted">{pending.content}</div>}
        </div>
        {pending.phrase && <label className="form-label">Type {pending.phrase} to continue
          <input className="field" value={typed} onChange={(event) => setTyped(event.target.value)} autoComplete="off" spellCheck={false} />
        </label>}
        {pending.reason && <label className="form-label">{pending.reason.label}
          <input className="field" aria-invalid={reasonTooLong} value={reason} onChange={(event) => setReason(event.target.value)} required />
        </label>}
        {reasonTooLong && <p role="alert" className="text-loss">Reasons are limited to 1,000 bytes.</p>}
        <div className="cluster justify-end">
          <button className="action" ref={cancel} type="button" onClick={() => finish(false)}>Cancel</button>
          <button className={`action ${pending.danger ? "danger" : "primary"}`} type="submit"
            disabled={Boolean((pending.phrase && typed !== pending.phrase) || (pending.reason && (!reason.trim() || reasonTooLong)))}>{pending.label ?? "Confirm"}</button>
        </div>
      </form>}
    </dialog>
  </Context.Provider>;
}

function isUndoConflict(cause: unknown) {
  return cause instanceof ApiError && (cause.status === 409 || cause.status === 404);
}

export function asError(cause: unknown) {
  return cause instanceof Error ? cause : new Error(String(cause));
}

export function useOfficeQuery<T>(key: string, fetchData: (signal: AbortSignal) => Promise<T>, interval = 0, resource?: Resource) {
  const { versions } = useOffice();
  const version = `${versions.all ?? 0}:${resource ? versions[resource] ?? 0 : 0}`;
  const query = useQuery(key, async (signal) => ({ value: await fetchData(signal), version }), interval);
  const previous = useRef(version);
  useEffect(() => {
    if (previous.current !== version) {
      previous.current = version;
      query.retry();
    }
  }, [query.retry, version]);
  return { ...query, data: query.data?.value, refreshing: query.data !== undefined && query.data.version !== version };
}

export function useOfficeAction(...resources: Resource[]) {
  const office = useOffice();
  const [error, setError] = useState<Error>();
  async function perform<T>(action: (approval: Approval) => Promise<T>, confirmation?: Confirmation) {
    setError(undefined);
    try {
      const approval = confirmation ? await office.confirm(confirmation) : { approved: true as const, reason: "" };
      if (approval.approved) return await office.perform(() => action(approval));
    } catch (cause) {
      setError(asError(cause));
    }
    return undefined;
  }
  async function run<T>(action: (approval: Approval) => Promise<Write<T>>, message: string, confirmation?: Confirmation, changes: Changes = resources) {
    const origin = focusTarget();
    return perform(async (approval) => {
      const result = await action(approval);
      office.changed(result, message, changes, origin);
      return result.data;
    }, confirmation);
  }
  async function undo(id: number, confirmation: Confirmation) {
    const origin = focusTarget();
    return perform(async () => {
      try {
        const result = await office.api.undo(id);
        office.changed(result, "Change undone.", "all", origin);
        return result.data;
      } catch (cause) {
        if (isUndoConflict(cause)) office.invalidateUndo();
        throw cause;
      }
    }, confirmation);
  }
  return { ...office, run, undo, perform, error };
}
