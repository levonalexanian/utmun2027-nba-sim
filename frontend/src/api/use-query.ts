import { useEffect, useMemo, useRef, useSyncExternalStore } from "react";
import { ApiError } from "./transport";

type Result<T> = { data?: T; error?: Error; stale: boolean; loading: boolean };
type FetchData<T> = (signal: AbortSignal) => Promise<T>;
type Listener<T> = { notify: () => void; fetchData: FetchData<T>; interval: number };

function createQuery<T>(expire?: () => void) {
  let result: Result<T> = { stale: false, loading: true };
  let controller: AbortController | undefined;
  let timer: ReturnType<typeof setTimeout> | undefined;
  let watchdog: ReturnType<typeof setTimeout> | undefined;
  let expiration: ReturnType<typeof setTimeout> | undefined;
  let lastSuccess: number | undefined;
  let firstFailure: number | undefined;
  let retryAt = 0;
  let refreshPending = false;
  const listeners = new Set<Listener<T>>();

  function publish(next: Result<T>) {
    result = next;
    for (const { notify } of listeners) notify();
  }

  function schedule() {
    clearTimeout(timer);
    if (controller || listeners.size === 0) return;
    const intervals = Array.from(listeners, ({ interval }) => interval).filter(Boolean);
    if (intervals.length && document.hidden && intervals.length === listeners.size) return;
    const due = refreshPending || lastSuccess === undefined ? Date.now() : lastSuccess + Math.min(...intervals);
    const delay = Math.max(0, due - Date.now(), retryAt - Date.now());
    if (Number.isFinite(delay)) timer = setTimeout(poll, delay);
  }

  async function poll() {
    const listener = listeners.values().next().value;
    if (!listener) return;
    const request = new AbortController();
    controller = request;
    refreshPending = false;
    if (!result.loading) publish({ ...result, loading: true });
    try {
      const data = await listener.fetchData(request.signal);
      if (request.signal.aborted) return;
      clearTimeout(watchdog);
      lastSuccess = Date.now();
      firstFailure = undefined;
      retryAt = 0;
      publish({ data, stale: false, loading: false });
    } catch (cause) {
      if (request.signal.aborted) return;
      const error = cause instanceof Error ? cause : new Error(String(cause));
      const now = Date.now();
      firstFailure ??= now;
      const intervals = Array.from(listeners, ({ interval }) => interval).filter(Boolean);
      retryAt = now + Math.max(intervals.length ? Math.min(...intervals) : 0, error instanceof ApiError ? error.retryAfter ?? 0 : 0);
      const staleAt = firstFailure + 30_000;
      publish({ ...result, error, stale: intervals.length > 0 && now >= staleAt, loading: false });
      clearTimeout(watchdog);
      if (intervals.length && now < staleAt) watchdog = setTimeout(() => publish({ ...result, stale: true }), staleAt - now);
    } finally {
      if (!request.signal.aborted) {
        controller = undefined;
        if (refreshPending || Array.from(listeners).some(({ interval }) => interval > 0)) {
          refreshPending ||= firstFailure !== undefined;
          schedule();
        }
      }
    }
  }

  function onVisibility() {
    if (!document.hidden && Array.from(listeners).some(({ interval }) => interval > 0)) refreshPending = true;
    schedule();
  }

  return {
    read: () => result,
    retry: () => {
      refreshPending = true;
      if (!(result.error instanceof ApiError && result.error.retryAfter)) retryAt = 0;
      schedule();
    },
    subscribe(listener: Listener<T>) {
      clearTimeout(expiration);
      if (!listeners.size) document.addEventListener("visibilitychange", onVisibility);
      listeners.add(listener);
      refreshPending ||= firstFailure !== undefined;
      schedule();
      return () => {
        listeners.delete(listener);
        if (listeners.size) { schedule(); return; }
        document.removeEventListener("visibilitychange", onVisibility);
        clearTimeout(timer);
        clearTimeout(watchdog);
        controller?.abort();
        controller = undefined;
        if (result.data !== undefined && result.loading) result = { ...result, loading: false };
        if (expire) expiration = setTimeout(expire, 30_000);
      };
    },
  };
}

const publicQueries = new Map<string, ReturnType<typeof createQuery<unknown>>>();

function queryFor<T>(key: string) {
  if (!key.startsWith("/api/") || key.startsWith("/api/admin/")) return createQuery<T>();
  const entry = publicQueries.get(key) ?? createQuery(() => publicQueries.delete(key));
  publicQueries.set(key, entry);
  return entry as ReturnType<typeof createQuery<T>>;
}

export function useQuery<T>(key: string, fetchData: FetchData<T>, interval = 0, _stagger = 0) {
  const query = useMemo(() => queryFor<T>(key), [key]);
  const load = useRef(fetchData);
  useEffect(() => { load.current = fetchData; }, [fetchData]);
  const subscribe = useMemo(() => (notify: () => void) =>
    query.subscribe({ notify, fetchData: (signal) => load.current(signal), interval }), [query, interval]);
  const result = useSyncExternalStore(subscribe, query.read, query.read);
  return { ...result, retry: query.retry };
}
