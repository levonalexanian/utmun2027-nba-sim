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

export function isRecord(value: unknown): value is Record<string, unknown> {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

function isProblem(value: unknown): value is ApiProblem {
  return isRecord(value) && typeof value.code === "string" && typeof value.message === "string"
    && "details" in value;
}

export function invalidResponse() {
  return new ApiError("The league server returned an unreadable response.", 200, "INVALID_RESPONSE");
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
  return async <T>(path: string, options: RequestOptions = {}): Promise<T> => {
    const { method = "GET", body, query, token, signal } = options;
    const url = apiUrl(path, query);
    const headers = new Headers({ Accept: "application/json" });
    const cacheable = method === "GET" && token === undefined && !path.startsWith("/admin/");
    if (token) headers.set("Authorization", `Bearer ${token}`);
    if (method !== "GET") headers.set("Content-Type", "application/json");
    const response = await fetcher(url, {
      method, headers, signal,
      cache: cacheable ? "no-cache" : "no-store",
      body: method === "GET" ? undefined : JSON.stringify(body ?? {}),
    });
    signal?.throwIfAborted();
    const data: unknown = await response.json().catch((error: unknown) => {
      signal?.throwIfAborted();
      if (error instanceof Error && error.name === "AbortError") throw error;
      return null;
    });
    signal?.throwIfAborted();
    if (!response.ok) {
      const problem = isRecord(data) && isProblem(data.error) ? data.error : undefined;
      throw new ApiError(
        problem?.message ?? `The league server returned HTTP ${response.status}.`,
        response.status, problem?.code ?? "HTTP_ERROR", problem?.details, retryDelay(response.headers.get("Retry-After")),
      );
    }
    if (!isRecord(data)) {
      throw invalidResponse();
    }
    return data as T;
  };
}
