import type { ApiProblem } from "./types";

export type Query = Record<string, string | number | undefined>;
export interface RequestOptions {
  method?: "GET" | "POST" | "PUT" | "PATCH";
  body?: unknown;
  query?: Query | undefined;
  token?: string;
  signal?: AbortSignal | undefined;
  validate?: (value: unknown) => boolean;
}
export type Transport = <T>(
  path: string,
  options?: RequestOptions,
) => Promise<T>;

export class ApiError extends Error {
  constructor(
    message: string,
    readonly status: number,
    readonly code: string,
    readonly details?: unknown,
    readonly retryAfter?: number,
  ) {
    super(message);
    this.name = "ApiError";
  }
}

export function isRecord(value: unknown): value is Record<string, unknown> {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

function isProblem(value: unknown): value is ApiProblem {
  return (
    isRecord(value) &&
    typeof value.code === "string" &&
    typeof value.message === "string" &&
    "details" in value
  );
}

export function invalidResponse(status = 200) {
  return new ApiError(
    "The league server returned an unreadable response.",
    status,
    "INVALID_RESPONSE",
  );
}

function retryDelay(header: string | null) {
  if (!header) return undefined;
  const seconds = Number(header);
  const delay = Number.isFinite(seconds)
    ? seconds * 1000
    : Date.parse(header) - Date.now();
  return Number.isFinite(delay) ? Math.max(0, delay) : undefined;
}

export function queryParams(query?: Query) {
  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(query ?? {})) {
    if (value !== undefined && value !== "") search.set(key, String(value));
  }
  search.sort();
  return search;
}

export function apiUrl(path: string, query?: Query) {
  const search = queryParams(query);
  return `/api${path}${search.size ? `?${search}` : ""}`;
}

function wait(ms: number, signal?: AbortSignal) {
  return new Promise<void>((resolve, reject) => {
    const timer = setTimeout(() => {
      signal?.removeEventListener("abort", cancel);
      resolve();
    }, ms);
    function cancel() {
      clearTimeout(timer);
      const cause: unknown = signal?.reason;
      reject(
        cause instanceof Error
          ? cause
          : new DOMException("The request was cancelled.", "AbortError"),
      );
    }
    signal?.addEventListener("abort", cancel, { once: true });
  });
}

export function httpTransport(fetcher = globalThis.fetch): Transport {
  const retryAt = { public: 0, read: 0, write: 0 };
  const decoded = new Map<
    string,
    { etag: string; data: WeakRef<object>; expires: number }
  >();

  return async <T>(path: string, options: RequestOptions = {}): Promise<T> => {
    const {
      method = "GET",
      body,
      query,
      token,
      signal: caller,
      validate,
    } = options;
    const url = apiUrl(path, query);
    const headers = new Headers({ Accept: "application/json" });
    const cacheable =
      method === "GET" && token === undefined && !path.startsWith("/admin/");
    const bucket = cacheable ? "public" : method === "GET" ? "read" : "write";
    const mutation =
      method !== "GET" &&
      path !== "/admin/trades/validate" &&
      path !== "/admin/simulate/preview";
    if (token) headers.set("Authorization", `Bearer ${token}`);
    if (method !== "GET") headers.set("Content-Type", "application/json");
    caller?.throwIfAborted();
    while (retryAt[bucket] > Date.now()) {
      const delay = retryAt[bucket] - Date.now();
      if (mutation)
        throw new ApiError(
          `Wait ${String(Math.ceil(delay / 1000))} seconds before submitting again.`,
          429,
          "RATE_LIMITED",
          undefined,
          delay,
        );
      await wait(Math.min(delay, 15_000), caller);
      caller?.throwIfAborted();
    }

    const deadline = new AbortController();
    const signal = caller
      ? AbortSignal.any([caller, deadline.signal])
      : deadline.signal;
    const timer = setTimeout(() => {
      deadline.abort(
        new ApiError(
          mutation
            ? "The request timed out. Its outcome is unknown. Check the audit log before submitting again."
            : "The league server took too long to respond.",
          408,
          mutation ? "WRITE_TIMEOUT" : "REQUEST_TIMEOUT",
        ),
      );
    }, 15_000);
    try {
      const response = await fetcher(url, {
        method,
        headers,
        signal,
        cache: cacheable ? "no-cache" : "no-store",
        ...(method === "GET" ? {} : { body: JSON.stringify(body ?? {}) }),
      });
      signal.throwIfAborted();
      const etag =
        cacheable && response.ok ? response.headers.get("ETag") : null;
      const previous = etag && decoded.get(url);
      const cached =
        previous && previous.etag === etag && previous.expires > Date.now()
          ? previous.data.deref()
          : undefined;
      if (cached) void response.body?.cancel().catch(() => undefined);
      const data: unknown =
        cached ??
        (await response.json().catch((error: unknown) => {
          signal.throwIfAborted();
          if (error instanceof Error && error.name === "AbortError")
            throw error;
          return null;
        }));
      signal.throwIfAborted();
      if (!response.ok) {
        const problem =
          isRecord(data) && isProblem(data.error) ? data.error : undefined;
        const retry = retryDelay(response.headers.get("Retry-After"));
        if (retry)
          retryAt[bucket] = Math.max(retryAt[bucket], Date.now() + retry);
        throw new ApiError(
          problem?.message ??
            `The league server returned HTTP ${String(response.status)}.`,
          response.status,
          problem?.code ?? "HTTP_ERROR",
          problem?.details,
          retry,
        );
      }
      if (!isRecord(data) || (validate && !validate(data)))
        throw invalidResponse(response.status);
      if (etag) {
        decoded.delete(url);
        if (decoded.size >= 64) {
          const oldest = decoded.keys().next().value;
          if (oldest !== undefined) decoded.delete(oldest);
        }
        decoded.set(url, {
          etag,
          data: new WeakRef(data),
          expires: Date.now() + 30_000,
        });
      }
      return data as T;
    } catch (error) {
      signal.throwIfAborted();
      throw error;
    } finally {
      clearTimeout(timer);
    }
  };
}
