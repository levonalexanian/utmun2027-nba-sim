import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useEffectEvent,
  useLayoutEffect,
  useRef,
  useState,
  type ReactNode,
} from "react";
import type { OfficeApi } from "../api/client";
import { ApiError } from "../api/transport";
import type { SimulationJob, Write } from "../api/types";
import { useQuery } from "../api/use-query";
import { useLeagueStatus } from "../ui/status";
import { ErrorPanel } from "../ui/ui";
import { readSession, writeSession } from "./session-storage";

export interface Confirmation {
  title: string;
  detail?: string | undefined;
  content?: ReactNode;
  label?: string;
  phrase?: string | undefined;
  danger?: boolean;
  reason?: { label: string; initial?: string | undefined } | undefined;
  signal?: AbortSignal;
  actorNote?: string;
}
interface Approval {
  approved: true;
  reason: string;
  actorNote?: string;
}
type ConfirmationResult = Approval | { approved: false };
type Resource =
  | "overview"
  | "audit"
  | "settings"
  | "popularity"
  | "teams"
  | "contracts"
  | "trades"
  | "trade-validation"
  | "expansion"
  | "draft"
  | "free-agency"
  | "playoffs"
  | "simulation";
type Changes = Resource[] | "all";
interface Toast {
  id: number;
  undoable: boolean;
  message: string;
  origin: HTMLElement | null;
}
interface Receipt {
  id: number;
  job?: SimulationJob;
}
const jobStorage = "league-office-simulation-job";

interface OfficeContextValue {
  api: OfficeApi;
  receipt: Receipt | undefined;
  track: (job: SimulationJob) => void;
  simulation: {
    job: SimulationJob | undefined;
    result: SimulationJob | undefined;
    missing: boolean;
    error: Error | undefined;
    retry: () => void;
    dismiss: () => void;
  };
  confirm: (confirmation: Confirmation) => Promise<ConfirmationResult>;
  perform: <T>(
    action: () => Promise<T>,
    origin: HTMLElement | null,
    keepToast?: boolean,
  ) => Promise<T | undefined>;
  busy: boolean;
  versions: Partial<Record<Resource | "all", number>>;
  refresh: (changes: Changes) => void;
  changed: (
    result: Pick<Write<unknown>, "auditId" | "undoable">,
    message: string,
    changes: Changes,
    origin: HTMLElement | null,
  ) => void;
  undoChange: (
    id: number,
    origin: HTMLElement | null,
  ) => ReturnType<OfficeApi["undo"]>;
  report: (error: Error) => void;
}
const Context = createContext<OfficeContextValue | null>(null);

export function useOffice() {
  const value = useContext(Context);
  if (!value) throw new Error("League Office is unavailable.");
  return value;
}

const focusTarget = () =>
  document.activeElement instanceof HTMLElement ? document.activeElement : null;

export function OfficeProvider({
  api,
  header,
  children,
}: {
  api: OfficeApi;
  header: ReactNode;
  children: ReactNode;
}) {
  const [receipt, setReceipt] = useState<Receipt | undefined>(() => {
    const id = Number(readSession(jobStorage));
    return Number.isSafeInteger(id) && id > 0 ? { id } : undefined;
  });
  const [simulationResult, setSimulationResult] = useState<SimulationJob>();
  const [simulationMissing, setSimulationMissing] = useState(false);
  const jobQuery = useQuery(
    `office-job:${String(receipt?.id ?? "idle")}`,
    (signal) => (receipt ? api.job(receipt.id, signal) : Promise.resolve(null)),
    receipt ? 1000 : 0,
  );
  const job = jobQuery.data ?? receipt?.job;
  const [versions, setVersions] = useState<OfficeContextValue["versions"]>({});
  const [pending, setPending] = useState<Confirmation>();
  const [typed, setTyped] = useState("");
  const [actorNote, setActorNote] = useState("");
  const [reason, setReason] = useState("");
  const [toast, setToast] = useState<Toast>();
  const [toastError, setToastError] = useState<Error>();
  const [toastFocused, setToastFocused] = useState(false);
  const [failure, report] = useState<Error>();
  const toastElement = useRef<HTMLDivElement>(null);
  const restore = useRef<HTMLElement | null>(null);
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
    const resources =
      changes === "all"
        ? ["all" as const]
        : new Set<Resource>(["overview", "audit", ...changes]);
    setVersions((current) => {
      const next = { ...current };
      for (const resource of resources)
        next[resource] = (current[resource] ?? 0) + 1;
      return next;
    });
    refreshStatus();
  }
  function confirm(options: Confirmation): Promise<ConfirmationResult> {
    if (options.signal?.aborted || resolver.current || running.current)
      return Promise.resolve({ approved: false });
    return new Promise((resolve) => {
      const cancel = () => {
        finish(false);
      };
      options.signal?.addEventListener("abort", cancel, { once: true });
      const origin = focusTarget();
      resolver.current = (result) => {
        options.signal?.removeEventListener("abort", cancel);
        if (
          !result.approved &&
          (document.activeElement === document.body ||
            dialog.current?.contains(document.activeElement)) &&
          origin?.isConnected
        )
          origin.focus();
        resolve(result);
      };
      setTyped("");
      setActorNote(options.actorNote ?? "");
      setReason(options.reason?.initial ?? "");
      setPending(options);
    });
  }
  function finish(approved: boolean) {
    dialog.current?.close();
    resolver.current?.(
      approved
        ? { approved, reason: reason.trim(), actorNote: actorNote.trim() }
        : { approved },
    );
    resolver.current = null;
    setPending(undefined);
  }
  function changed(
    result: Pick<Write<unknown>, "auditId" | "undoable">,
    message: string,
    changes: Changes,
    origin: HTMLElement | null,
  ) {
    refresh(changes);
    setToastFocused(false);
    setToastError(undefined);
    setToast({
      id: result.auditId,
      undoable: result.undoable,
      message,
      origin,
    });
  }
  async function perform<T>(
    action: () => Promise<T>,
    origin: HTMLElement | null,
    keepToast = false,
  ) {
    if (running.current || resolver.current) return undefined;
    running.current = true;
    setBusy(true);
    if (!keepToast) setToast(undefined);
    try {
      return await action();
    } catch (cause) {
      const unknownOutcome =
        cause instanceof ApiError && cause.code === "WRITE_TIMEOUT";
      if (
        !unknownOutcome &&
        !(cause instanceof DOMException && cause.name === "TimeoutError")
      )
        throw cause;
      refresh("all");
      const warning = new Error(
        "The request timed out. The change may have been saved. Check the audit log before trying again.",
      );
      report(warning);
      await api.audit({ limit: 1 }).catch(() => undefined);
      return undefined;
    } finally {
      if (!keepToast) restore.current = origin;
      running.current = false;
      setBusy(false);
    }
  }
  useLayoutEffect(() => {
    if (busy || !restore.current) return;
    const origin = restore.current;
    restore.current = null;
    if (document.activeElement !== document.body) return;
    const fallback = origin
      .closest("form, section")
      ?.querySelector<HTMLElement>(
        "input:enabled, select:enabled, textarea:enabled, button:enabled",
      );
    restoreFocus(origin.matches(":disabled") ? (fallback ?? null) : origin);
  }, [busy]);
  function restoreFocus(origin: HTMLElement | null) {
    if (origin?.isConnected) origin.focus();
    if (document.activeElement !== origin || !origin?.isConnected)
      document.getElementById("office-main")?.focus();
  }
  function dismiss() {
    if (toastElement.current?.contains(document.activeElement))
      restoreFocus(toast?.origin ?? null);
    setToastFocused(false);
    setToast(undefined);
  }
  async function undoChange(id: number, origin: HTMLElement | null) {
    try {
      const result = await api.undo(id);
      if (toastElement.current?.contains(document.activeElement))
        restoreFocus(origin);
      dismissSimulation();
      changed({ ...result, undoable: false }, "Change undone.", "all", origin);
      return result;
    } catch (cause) {
      if (
        cause instanceof ApiError &&
        (cause.status === 404 || cause.code === "STALE_UNDO")
      ) {
        if (toastElement.current?.contains(document.activeElement))
          restoreFocus(origin);
        setToastFocused(false);
        setToast((current) => current && { ...current, undoable: false });
        refresh([]);
      }
      throw cause;
    }
  }
  async function undo() {
    if (!toast || receipt) return;
    try {
      await perform(
        () => undoChange(toast.id, toast.origin),
        toast.origin,
        true,
      );
    } catch (cause) {
      setToastError(asError(cause));
    }
  }

  const settleSimulation = useEffectEvent((result?: SimulationJob) => {
    setReceipt(undefined);
    writeSession(jobStorage, null);
    setSimulationResult(result);
    setSimulationMissing(!result);
    const changes: Changes = [
      "simulation",
      "playoffs",
      "teams",
      "trade-validation",
    ];
    if (result?.auditId != null && (!toast || toast.id < result.auditId)) {
      changed(
        { auditId: result.auditId, undoable: true },
        result.status === "COMPLETED"
          ? "Simulation completed."
          : "Simulation stopped. Committed games are kept.",
        changes,
        null,
      );
    } else {
      refresh(changes);
    }
  });
  useEffect(() => {
    if (!receipt) return;
    const missing =
      jobQuery.error instanceof ApiError && jobQuery.error.status === 404;
    const finished = job && job.status !== "RUNNING" ? job : undefined;
    // eslint-disable-next-line react-hooks/set-state-in-effect -- A remote completion or deletion settles the locally persisted receipt.
    if (missing || finished) settleSimulation(missing ? undefined : finished);
  }, [job, jobQuery.error, receipt]);

  useEffect(
    () => () => {
      resolver.current?.({ approved: false });
      resolver.current = null;
    },
    [],
  );
  useEffect(() => {
    if (pending && !dialog.current?.open) {
      dialog.current?.showModal();
      cancel.current?.focus();
    }
  }, [pending]);
  useEffect(() => {
    if (!toast || toastError || busy || toastFocused) return;
    const timeout = setTimeout(() => {
      setToast(undefined);
    }, 10_000);
    return () => {
      clearTimeout(timeout);
    };
  }, [toast, toastError, busy, toastFocused]);

  const simulation = {
    job,
    result: simulationResult,
    missing: simulationMissing,
    error: jobQuery.error,
    retry: jobQuery.retry,
    dismiss: dismissSimulation,
  };
  const watchToastFocus = useCallback((node: HTMLDivElement | null) => {
    toastElement.current = node;
    if (!node) return;
    const enter = () => {
      setToastFocused(true);
    };
    const leave = (event: FocusEvent) => {
      if (
        !(event.relatedTarget instanceof Node) ||
        !node.contains(event.relatedTarget)
      )
        setToastFocused(false);
    };
    node.addEventListener("focusin", enter);
    node.addEventListener("focusout", leave);
    return () => {
      toastElement.current = null;
      node.removeEventListener("focusin", enter);
      node.removeEventListener("focusout", leave);
    };
  }, []);
  const noteTooLong = actorNoteTooLong(actorNote);
  const reasonTooLong =
    pending?.reason && new TextEncoder().encode(reason.trim()).length > 1000;
  return (
    <Context.Provider
      value={{
        api,
        receipt,
        track,
        simulation,
        confirm,
        perform,
        busy,
        versions,
        refresh,
        changed,
        undoChange,
        report,
      }}
    >
      <div className="office-top">
        {header}
        <div className="sr-only" role="status" aria-atomic="true">
          {toast &&
            `Change #${String(toast.id)}. ${toast.message}${toast.undoable ? " Undo available." : ""}`}
        </div>
        {failure && (
          <div className="office-toast">
            <ErrorPanel error={failure} />
            <button
              className="action"
              onClick={() => {
                report(undefined);
              }}
            >
              Dismiss error
            </button>
          </div>
        )}
        {toast && (
          <div className="office-toast" ref={watchToastFocus}>
            <div>
              <p>{toast.message}</p>
              {toastError && (
                <div className="mt-2">
                  <ErrorPanel error={toastError} />
                </div>
              )}
            </div>
            <div className="cluster">
              {toast.undoable && (
                <button
                  className="action primary"
                  type="button"
                  onClick={() => {
                    void undo();
                  }}
                  aria-disabled={busy || Boolean(pending) || Boolean(receipt)}
                >
                  Undo
                </button>
              )}
              <button
                className="action"
                type="button"
                disabled={busy}
                onClick={dismiss}
              >
                Dismiss
              </button>
            </div>
          </div>
        )}
      </div>
      {children}
      <dialog
        ref={dialog}
        className="panel panel-pad"
        aria-labelledby="confirm-title"
        aria-describedby={pending?.detail ? "confirm-detail" : undefined}
        onCancel={(event) => {
          event.preventDefault();
          finish(false);
        }}
      >
        {pending && (
          <form
            className="stack"
            onSubmit={(event) => {
              event.preventDefault();
              if (
                !noteTooLong &&
                (!pending.phrase || typed === pending.phrase) &&
                (!pending.reason || (reason.trim() && !reasonTooLong))
              )
                finish(true);
            }}
          >
            <div className="grid gap-3">
              <h2 id="confirm-title" className="text-[32px]">
                {pending.title}
              </h2>
              {pending.detail && (
                <p
                  id="confirm-detail"
                  tabIndex={pending.detail.length > 100 ? 0 : undefined}
                  className="text-muted"
                >
                  {pending.detail}
                </p>
              )}
              {pending.content && (
                <div className="text-muted">{pending.content}</div>
              )}
            </div>
            {pending.phrase && (
              <label className="form-label">
                Type {pending.phrase} to continue
                <input
                  className="field"
                  value={typed}
                  onChange={(event) => {
                    setTyped(event.target.value);
                  }}
                  autoComplete="off"
                  spellCheck={false}
                />
              </label>
            )}
            {pending.reason && (
              <label className="form-label">
                {pending.reason.label}
                <input
                  className="field"
                  aria-invalid={Boolean(reasonTooLong)}
                  value={reason}
                  onChange={(event) => {
                    setReason(event.target.value);
                  }}
                  required
                />
              </label>
            )}
            {pending.actorNote !== undefined && (
              <ActorNote value={actorNote} change={setActorNote} />
            )}
            {reasonTooLong && (
              <p role="alert" className="text-loss">
                Keep the reason within 1,000 bytes.
              </p>
            )}
            <div className="cluster justify-end">
              <button
                className="action"
                ref={cancel}
                type="button"
                onClick={() => {
                  finish(false);
                }}
              >
                Cancel
              </button>
              <button
                className={`action ${pending.danger ? "danger" : "primary"}`}
                type="submit"
                disabled={
                  noteTooLong ||
                  Boolean(reasonTooLong) ||
                  Boolean(pending.phrase && typed !== pending.phrase) ||
                  Boolean(pending.reason && !reason.trim())
                }
              >
                {pending.label ?? "Confirm"}
              </button>
            </div>
          </form>
        )}
      </dialog>
    </Context.Provider>
  );
}

export function actorNoteTooLong(value: string) {
  return new TextEncoder().encode(value.trim()).length > 300;
}

export function ActorNote({
  value,
  change,
}: {
  value: string;
  change: (value: string) => void;
}) {
  const invalid = actorNoteTooLong(value);
  return (
    <div>
      <label className="form-label">
        Private actor note (optional)
        <input
          className="field"
          value={value}
          aria-invalid={invalid}
          onChange={(event) => {
            change(event.target.value);
          }}
        />
      </label>
      {invalid && (
        <p role="alert" className="text-loss">
          Keep the private note within 300 bytes.
        </p>
      )}
    </div>
  );
}

export function asError(cause: unknown) {
  return cause instanceof Error ? cause : new Error(String(cause));
}

export function useOfficeQuery<T>(
  key: string,
  fetchData: (signal: AbortSignal) => Promise<T>,
  interval = 0,
  resource?: Resource,
) {
  const { versions } = useOffice();
  const version = `${String(versions.all ?? 0)}:${String(resource ? (versions[resource] ?? 0) : 0)}`;
  const { retry, ...query } = useQuery(
    key,
    async (signal) => ({ value: await fetchData(signal), version }),
    interval,
  );
  const previous = useRef(version);
  useEffect(() => {
    if (previous.current !== version) {
      previous.current = version;
      retry();
    }
  }, [retry, version]);
  return {
    ...query,
    retry,
    data: query.data?.value,
    refreshing: query.data !== undefined && query.data.version !== version,
  };
}

export function useOfficeAction(...resources: Resource[]) {
  const office = useOffice();
  const [error, setError] = useState<Error>();
  const lifetime = useRef<AbortController>(null);
  useLayoutEffect(() => {
    const controller = new AbortController();
    lifetime.current = controller;
    return () => {
      controller.abort();
    };
  }, []);
  async function perform<T>(
    action: (approval: Approval) => Promise<T>,
    confirmation?: Confirmation,
  ) {
    const signal = lifetime.current?.signal;
    if (!signal) return;
    const ended = () => signal.aborted;
    if (ended()) return;
    const origin = focusTarget();
    setError(undefined);
    try {
      const approval = confirmation
        ? await office.confirm({ ...confirmation, signal })
        : { approved: true as const, reason: "" };
      if (approval.approved && !ended())
        return await office.perform(() => action(approval), origin);
    } catch (cause) {
      const error = asError(cause);
      if (error instanceof ApiError && error.code === "STALE_DRAFT")
        office.refresh(["draft"]);
      if (ended())
        office.report(
          new Error(
            `${confirmation?.label ?? (origin instanceof HTMLButtonElement ? origin.textContent : "Office action")} failed. ${error.message}`,
          ),
        );
      else setError(error);
    }
    return undefined;
  }
  async function run<T>(
    action: (approval: Approval) => Promise<Write<T>>,
    message: string,
    confirmation?: Confirmation,
    changes: Changes = resources,
  ) {
    const origin = focusTarget();
    return perform(async (approval) => {
      const result = await action(approval);
      office.changed(result, message, changes, origin);
      return result.data;
    }, confirmation);
  }
  async function undo(id: number, confirmation: Confirmation) {
    const origin = focusTarget();
    return perform(
      async () => (await office.undoChange(id, origin)).data,
      confirmation,
    );
  }
  return { ...office, run, undo, perform, error };
}
