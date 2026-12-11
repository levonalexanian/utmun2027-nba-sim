import { useCallback, useEffect, useRef, useState } from "react";
import { ApiError } from "./transport";

type Result<T> = { data?: T; error?: Error; stale: boolean };
const empty = { stale: false };

export function useQuery<T>(key: string, fetchData: (signal: AbortSignal) => Promise<T>, interval = 0, stagger = 0) {
  const load = useRef(fetchData);
  useEffect(() => { load.current = fetchData; });
  const [version, setVersion] = useState(0);
  const [result, setResult] = useState<Result<T> & { key: string }>({ key, ...empty });
  const [loading, setLoading] = useState(true);
  const retry = useCallback(() => setVersion((value) => value + 1), []);

  useEffect(() => {
    const controller = new AbortController();
    let timer: ReturnType<typeof setTimeout>;
    let watchdog: ReturnType<typeof setTimeout>;
    let running = false;
    let nextAllowed = 0;
    let firstFailure: number | undefined;
    const defer = (delay: number) => { timer = setTimeout(poll, delay); };
    async function poll() {
      if (controller.signal.aborted || running) return;
      if (interval && document.hidden) return;
      if (Date.now() < nextAllowed) return defer(nextAllowed - Date.now());
      running = true;
      setLoading(true);
      try {
        const data = await load.current(controller.signal);
        if (controller.signal.aborted) return;
        firstFailure = undefined;
        setResult({ key, data, stale: false });
      } catch (cause) {
        if (controller.signal.aborted) return;
        const error = cause instanceof Error ? cause : new Error(String(cause));
        firstFailure ??= Date.now();
        if (error instanceof ApiError && error.retryAfter) nextAllowed = Date.now() + error.retryAfter;
        setResult((old) => ({ key, data: old.key === key ? old.data : undefined, error, stale: Date.now() - firstFailure! >= 30_000 }));
        if (interval) {
          clearTimeout(watchdog);
          watchdog = setTimeout(() => {
            if (firstFailure) setResult((old) => old.key === key ? { ...old, stale: true } : old);
          }, Math.max(0, 30_000 - (Date.now() - firstFailure)));
        }
      } finally {
        running = false;
        if (!controller.signal.aborted) {
          setLoading(false);
          if (interval && !document.hidden) defer(Math.max(interval, nextAllowed - Date.now()));
        }
      }
    }
    function onVisibility() {
      clearTimeout(timer);
      if (!document.hidden) defer(stagger);
    }
    defer(stagger);
    if (interval) document.addEventListener("visibilitychange", onVisibility);
    return () => {
      controller.abort();
      clearTimeout(timer);
      clearTimeout(watchdog);
      document.removeEventListener("visibilitychange", onVisibility);
    };
  }, [key, version, interval, stagger]);

  return { ...(result.key === key ? result : empty as Result<T>), loading: loading || result.key !== key, retry };
}
