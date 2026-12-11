import { createContext, useContext, useEffect, useRef, useState, type ReactNode } from "react";
import { type OfficeApi } from "../api/client";
import type { Write } from "../api/types";
import { useQuery } from "../api/use-query";
import { useLeagueStatus } from "../ui/status";
import { ErrorPanel } from "../ui/ui";

export type Confirmation = {
  title: string;
  detail?: ReactNode;
  label?: string;
  phrase?: string;
  danger?: boolean;
  reason?: { label: string; accept: (reason: string) => void };
};
type Pending = Confirmation & { resolve: (approved: boolean) => void };
type OfficeContextValue = {
  api: OfficeApi;
  confirm: (confirmation: Confirmation) => Promise<boolean>;
  revision: number;
  refresh: () => void;
  changed: (result: Pick<Write<unknown>, "auditId" | "undoable">, message: string) => void;
};
const Context = createContext<OfficeContextValue | null>(null);

export function useOffice() {
  const value = useContext(Context);
  if (!value) throw new Error("League Office is unavailable.");
  return value;
}

export function OfficeProvider({ api, header, children }: { api: OfficeApi; header: ReactNode; children: ReactNode }) {
  const [revision, setRevision] = useState(0);
  const [pending, setPending] = useState<Pending>();
  const [typed, setTyped] = useState("");
  const [reason, setReason] = useState("");
  const [toast, setToast] = useState<{ id: number; undoable: boolean; message: string }>();
  const [toastError, setToastError] = useState<Error>();
  const [undoing, setUndoing] = useState(false);
  const confirmLock = useRef(false);
  const dialog = useRef<HTMLDialogElement>(null);
  const cancel = useRef<HTMLButtonElement>(null);
  const { refresh: refreshStatus } = useLeagueStatus();

  function refresh() {
    setRevision((value) => value + 1);
    refreshStatus();
  }
  function confirm(options: Confirmation) {
    if (confirmLock.current) return Promise.resolve(false);
    confirmLock.current = true;
    return new Promise<boolean>((resolve) => {
      setTyped("");
      setReason("");
      setPending({ ...options, resolve });
    });
  }
  function finish(accepted: boolean) {
    confirmLock.current = false;
    dialog.current?.close();
    if (accepted) pending?.reason?.accept(reason.trim());
    pending?.resolve(accepted);
    setPending(undefined);
  }
  function changed(result: Pick<Write<unknown>, "auditId" | "undoable">, message: string) {
    refresh();
    setToastError(undefined);
    setToast({ id: result.auditId, undoable: result.undoable, message });
  }
  async function undo() {
    if (!toast || undoing) return;
    setUndoing(true);
    try {
      const result = await api.undo(toast.id);
      changed({ ...result, undoable: false }, "Change undone.");
    } catch (cause) {
      setToastError(asError(cause));
    } finally {
      setUndoing(false);
    }
  }

  useEffect(() => {
    if (pending && !dialog.current?.open) {
      dialog.current?.showModal();
      cancel.current?.focus();
    }
  }, [pending]);
  useEffect(() => {
    if (!toast || toastError || undoing) return;
    const timeout = setTimeout(() => setToast(undefined), 10_000);
    return () => clearTimeout(timeout);
  }, [toast, toastError, undoing]);

  return <Context.Provider value={{ api, confirm, revision, refresh, changed }}>
    <div className="office-top">
      {header}
      {toast && <div className="office-toast">
        <div>
          <p role="status">{toast.message}</p>
          {toastError && <div className="mt-2"><ErrorPanel error={toastError} /></div>}
        </div>
        <div className="cluster">
          {toast.undoable && <button className="action primary" type="button" onClick={undo} disabled={undoing}>Undo</button>}
          <button className="action" type="button" onClick={() => setToast(undefined)}>Dismiss</button>
        </div>
      </div>}
    </div>
    {children}
    <dialog ref={dialog} className="panel panel-pad" aria-labelledby="confirm-title"
      onCancel={(event) => { event.preventDefault(); finish(false); }}>
      {pending && <form className="stack" onSubmit={(event) => {
        event.preventDefault();
        if ((!pending.phrase || typed === pending.phrase) && (!pending.reason || reason.trim())) finish(true);
      }}>
        <div className="grid gap-3">
          <h2 id="confirm-title" className="text-[32px]">{pending.title}</h2>
          {pending.detail && <div className="text-muted">{pending.detail}</div>}
        </div>
        {pending.phrase && <label className="form-label">Type {pending.phrase} to continue
          <input className="field" value={typed} onChange={(event) => setTyped(event.target.value)} autoComplete="off" spellCheck={false} />
        </label>}
        {pending.reason && <label className="form-label">{pending.reason.label}
          <input className="field" value={reason} onChange={(event) => setReason(event.target.value)} required />
        </label>}
        <div className="cluster justify-end">
          <button className="action" ref={cancel} type="button" onClick={() => finish(false)}>Cancel</button>
          <button className={`action ${pending.danger ? "danger" : "primary"}`} type="submit"
            disabled={Boolean((pending.phrase && typed !== pending.phrase) || (pending.reason && !reason.trim()))}>{pending.label ?? "Confirm"}</button>
        </div>
      </form>}
    </dialog>
  </Context.Provider>;
}

export function asError(cause: unknown) {
  return cause instanceof Error ? cause : new Error(String(cause));
}

export function useOfficeQuery<T>(key: string, fetchData: (signal: AbortSignal) => Promise<T>, interval?: number) {
  const { revision } = useOffice();
  const query = useQuery(key, fetchData, interval);
  const previous = useRef(revision);
  useEffect(() => {
    if (revision !== previous.current) {
      previous.current = revision;
      query.retry();
    }
  }, [revision, query.retry]);
  return query;
}

export function useOfficeAction() {
  const office = useOffice();
  const lock = useRef(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<Error>();
  async function perform<T>(action: () => Promise<T>, confirmation?: Confirmation) {
    if (lock.current) return undefined;
    lock.current = true;
    setError(undefined);
    try {
      if (confirmation && !await office.confirm(confirmation)) return undefined;
      setBusy(true);
      return await action();
    } catch (cause) {
      setError(asError(cause));
      return undefined;
    } finally {
      setBusy(false);
      lock.current = false;
    }
  }
  async function run<T>(action: () => Promise<Write<T>>, message: string, confirmation?: Confirmation) {
    const result = await perform(action, confirmation);
    if (result) office.changed(result, message);
    return result?.data;
  }
  return { ...office, run, perform, busy, error };
}
