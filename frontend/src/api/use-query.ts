import { useEffect, useMemo, useRef, useSyncExternalStore } from "react";
import { ApiError } from "./transport";

interface Result<T> {
  data?: T;
  error?: Error;
  stale: boolean;
  loading: boolean;
}
type FetchData<T> = (signal: AbortSignal) => Promise<T>;
interface Listener<T> {
  notify: () => void;
  fetchData: FetchData<T>;
  interval: number;
  firstDelay: number;
}

const empty = { stale: false, loading: false };
const requestTimeout = 15_000;
const staleDelay = 30_000;
const retention = 30_000;

function createQuery<T>(expire?: () => void, phase = 0) {
  let resumeAt: number | undefined;
  let result: Result<T> = empty;
  let controller: AbortController | undefined;
  let timer: ReturnType<typeof setTimeout> | undefined;
  let deadline: ReturnType<typeof setTimeout> | undefined;
  let watchdog: ReturnType<typeof setTimeout> | undefined;
  let expiration: ReturnType<typeof setTimeout> | undefined;
  let settledAt = 0;
  let firstRefresh = true;
  let firstFailure: number | undefined;
  let retryAt = 0;
  let refreshPending = false;
  const listeners = new Set<Listener<T>>();

  function publish(next: Result<T>) {
    result = next;
    for (const { notify } of listeners) notify();
  }

  function pollInterval() {
    return Math.min(
      ...Array.from(listeners, ({ interval, firstDelay }) =>
        firstRefresh ? firstDelay : interval,
      ).filter(Boolean),
    );
  }

  function schedule() {
    clearTimeout(timer);
    if (controller || !listeners.size || (document.hidden && !refreshPending))
      return;
    const now = Date.now();
    const due = refreshPending
      ? now
      : (resumeAt ?? settledAt + pollInterval() + (firstRefresh ? phase : 0));
    const delay = Math.max(0, due - now, retryAt - now);
    if (Number.isFinite(delay))
      timer = setTimeout(
        delay > 2_147_483_647 ? schedule : poll,
        Math.min(delay, 2_147_483_647),
      );
  }

  function markStale() {
    clearTimeout(watchdog);
    if (firstFailure === undefined || result.stale || result.data === undefined)
      return;
    if (!Number.isFinite(pollInterval())) {
      if (expire) publish({ ...result, stale: true });
      return;
    }
    const delay = firstFailure + staleDelay - Date.now();
    if (delay <= 0) publish({ ...result, stale: true });
    else watchdog = setTimeout(markStale, delay);
  }

  async function poll() {
    const listener = listeners.values().next().value;
    if (!listener || (document.hidden && !refreshPending)) return;
    const request = new AbortController();
    controller = request;
    if (!refreshPending && resumeAt === undefined) firstRefresh = false;
    resumeAt = undefined;
    refreshPending = false;
    if (!expire || result.data === undefined)
      publish({ ...result, loading: true });
    const startedAt = Date.now();

    function settle() {
      clearTimeout(deadline);
      controller = undefined;
      settledAt = Date.now();
      schedule();
    }

    function fail(cause: unknown, failedAt: number) {
      const error = cause instanceof Error ? cause : new Error(String(cause));
      firstFailure ??= failedAt;
      const retry = error instanceof ApiError ? error.retryAfter : undefined;
      retryAt = retry
        ? Date.now() + retry + Math.floor(Math.random() * 500)
        : 0;
      const missing = error instanceof ApiError && error.status === 404;
      publish({ ...(missing ? empty : result), error, loading: false });
      markStale();
      settle();
    }

    deadline = setTimeout(() => {
      request.abort();
      fail(new Error("The league server took too long to respond."), startedAt);
    }, requestTimeout);

    try {
      const data = await listener.fetchData(request.signal);
      if (controller !== request) return;
      clearTimeout(watchdog);
      firstFailure = undefined;
      retryAt = 0;
      if (
        result.loading ||
        result.error ||
        result.stale ||
        !Object.is(result.data, data)
      ) {
        publish({ data, stale: false, loading: false });
      }
      settle();
    } catch (cause) {
      if (controller === request) fail(cause, Date.now());
    }
  }

  function onVisibility() {
    if (!document.hidden && !controller) {
      const interval = pollInterval();
      if (!expire && Number.isFinite(interval)) {
        firstRefresh = true;
        refreshPending = true;
      } else if (
        Date.now() >=
        settledAt + interval + (firstRefresh ? phase : 0)
      ) {
        firstRefresh = true;
        resumeAt = Date.now() + phase;
      }
    }
    schedule();
  }

  return {
    read: () => result,
    retry: () => {
      refreshPending = true;
      schedule();
    },
    subscribe(listener: Listener<T>) {
      clearTimeout(expiration);
      if (!listeners.size) {
        document.addEventListener("visibilitychange", onVisibility);
        firstRefresh = true;
        refreshPending = true;
      }
      listeners.add(listener);
      markStale();
      schedule();
      return () => {
        listeners.delete(listener);
        if (listeners.size) {
          markStale();
          schedule();
          return;
        }
        document.removeEventListener("visibilitychange", onVisibility);
        clearTimeout(timer);
        clearTimeout(watchdog);
        clearTimeout(deadline);
        controller?.abort();
        controller = undefined;
        if (result.loading) result = { ...result, loading: false };
        if (expire)
          expiration = setTimeout(
            expire,
            Math.min(2_147_483_647, Math.max(retention, retryAt - Date.now())),
          );
      };
    },
  };
}

const publicQueries = new Map<
  string,
  ReturnType<typeof createQuery<unknown>>
>();

export function retainedQueryCount() {
  return publicQueries.size;
}

function queryFor<T>(key: string) {
  if (!key.startsWith("/api/") || key.startsWith("/api/admin/"))
    return createQuery<T>();
  const lookup = () =>
    publicQueries.get(key) as ReturnType<typeof createQuery<T>> | undefined;
  return {
    read: (): Result<T> => lookup()?.read() ?? empty,
    retry: () => lookup()?.retry(),
    subscribe(listener: Listener<T>) {
      let entry = lookup();
      if (!entry) {
        const phase = Math.floor(Math.random() * 500);
        entry = createQuery<T>(() => publicQueries.delete(key), phase);
        publicQueries.set(key, entry);
      }
      return entry.subscribe(listener);
    },
  };
}

export function useQuery<T>(
  key: string,
  fetchData: FetchData<T>,
  interval = 0,
  firstDelay = interval,
) {
  const query = useMemo(() => queryFor<T>(key), [key]);
  const load = useRef(fetchData);
  useEffect(() => {
    load.current = fetchData;
  }, [fetchData]);
  const subscribe = useMemo(
    () => (notify: () => void) =>
      query.subscribe({
        notify,
        fetchData: (signal) => load.current(signal),
        interval,
        firstDelay,
      }),
    [query, interval, firstDelay],
  );
  const result: Result<T> = useSyncExternalStore(
    subscribe,
    query.read,
    query.read,
  );
  return { ...result, retry: query.retry };
}
