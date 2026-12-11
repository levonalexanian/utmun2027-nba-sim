import type { ApiProblem } from "./types";

export type Query = Record<string, string | number | undefined>;
export type RequestOptions = {
  method?: "GET" | "POST" | "PUT" | "PATCH";
  body?: unknown;
  query?: Query;
  token?: string;
  signal?: AbortSignal;
};
export type Transport = <T>(path: string, options?: RequestOptions) => Promise<T>;

export class ApiError extends Error {
  constructor(message: string, readonly status: number, readonly code: string, readonly details?: unknown, readonly retryAfter?: number) {
    super(message);
    this.name = "ApiError";
  }
}

function retryDelay(header: string | null) {
  if (!header) return undefined;
  const seconds = Number(header);
  const delay = Number.isFinite(seconds) ? seconds * 1000 : Date.parse(header) - Date.now();
  return Number.isFinite(delay) ? Math.max(0, delay) : undefined;
}

export function apiUrl(path: string, query?: Query) {
  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(query ?? {})) {
    if (value !== undefined && value !== "") search.set(key, String(value));
  }
  search.sort();
  return `/api${path}${search.size ? `?${search}` : ""}`;
}

export function httpTransport(fetcher = globalThis.fetch): Transport {
  const cache = new Map<string, { etag: string; data: unknown }>();
  return async <T>(path: string, options: RequestOptions = {}): Promise<T> => {
    const { method = "GET", body, query, token, signal } = options;
    const url = apiUrl(path, query);
    const headers = new Headers({ Accept: "application/json" });
    const cacheable = method === "GET" && !path.startsWith("/admin/");
    const cached = cacheable ? cache.get(url) : undefined;
    if (cached) headers.set("If-None-Match", cached.etag);
    if (token) headers.set("Authorization", `Bearer ${token}`);
    if (method !== "GET") headers.set("Content-Type", "application/json");
    const response = await fetcher(url, {
      method, headers, signal,
      cache: cacheable ? "no-cache" : "no-store",
      body: method === "GET" ? undefined : JSON.stringify(body ?? {}),
    });
    if (response.status === 304 && cached) return cached.data as T;
    const data = await response.json().catch(() => null) as (T & { error?: ApiProblem }) | null;
    if (!response.ok || data === null) {
      throw new ApiError(
        data?.error?.message ?? (response.ok ? "The league server returned an unreadable response." : `The league server returned HTTP ${response.status}.`),
        response.status, data?.error?.code ?? "HTTP_ERROR", data?.error?.details, retryDelay(response.headers.get("Retry-After")),
      );
    }
    const etag = response.headers.get("ETag");
    if (cacheable && etag) {
      cache.delete(url);
      cache.set(url, { etag, data });
      if (cache.size > 150) cache.delete(cache.keys().next().value!);
    } else if (cacheable) {
      cache.delete(url);
    }
    return data;
  };
}
