import { act, cleanup, renderHook } from "@testing-library/react";
import { renderToString } from "react-dom/server";
import { afterEach, beforeEach, expect, it, vi } from "vitest";
import { ApiError } from "./transport";
import { retainedQueryCount, useQuery } from "./use-query";

function deferred<T>() {
  let resolve!: (value: T) => void;
  const promise = new Promise<T>((done) => {
    resolve = done;
  });
  return { promise, resolve };
}

function advance(ms = 0) {
  return act(() => vi.advanceTimersByTimeAsync(ms));
}

let hidden: boolean;
beforeEach(() => {
  hidden = false;
  vi.spyOn(Math, "random").mockReturnValue(0);
  vi.spyOn(document, "hidden", "get").mockImplementation(() => hidden);
  vi.useFakeTimers();
  vi.setSystemTime(new Date("2026-12-11T15:00:00Z"));
});

afterEach(async () => {
  try {
    cleanup();
    expect(vi.getTimerCount()).toBe(retainedQueryCount());
    await vi.advanceTimersByTimeAsync(61_000);
    expect(vi.getTimerCount()).toBe(0);
    expect(retainedQueryCount()).toBe(0);
  } finally {
    vi.useRealTimers();
    vi.restoreAllMocks();
  }
});

it("shares reads with concurrent subscribers and revalidates retained one-shot data on remount", async () => {
  const fetchData = vi
    .fn()
    .mockResolvedValueOnce("opening night")
    .mockResolvedValueOnce("tipoff")
    .mockResolvedValueOnce("half time");
  const first = renderHook(() => useQuery("/api/shared-read", fetchData));
  const second = renderHook(() => useQuery("/api/shared-read", fetchData));
  await advance();
  expect(first.result.current.data).toBe("opening night");
  expect(second.result.current.data).toBe("opening night");
  expect(fetchData).toHaveBeenCalledTimes(1);
  first.unmount();
  second.unmount();

  const remount = renderHook(() => useQuery("/api/shared-read", fetchData));
  expect(remount.result.current.data).toBe("opening night");
  await advance();
  expect(remount.result.current.data).toBe("tipoff");
  remount.unmount();

  await advance(30_000);
  const expired = renderHook(() => useQuery("/api/shared-read", fetchData));
  expect(expired.result.current.data).toBeUndefined();
  await advance();
  expect(expired.result.current.data).toBe("half time");
  expect(fetchData).toHaveBeenCalledTimes(3);
});

it("polls once at the fastest subscribed interval and slows down when that subscriber leaves", async () => {
  const fetchData = vi.fn().mockResolvedValue("scores");
  const slow = renderHook(() => useQuery("/api/polls", fetchData, 15_000));
  const fast = renderHook(() => useQuery("/api/polls", fetchData, 5_000));
  await advance(4_999);
  expect(fetchData).toHaveBeenCalledTimes(1);
  await advance(1);
  expect(fetchData).toHaveBeenCalledTimes(2);
  fast.unmount();
  await advance(14_999);
  expect(fetchData).toHaveBeenCalledTimes(2);
  await advance(1);
  expect(fetchData).toHaveBeenCalledTimes(3);
  expect(slow.result.current.data).toBe("scores");
});

it("runs initial and explicit reads while hidden, respecting Retry-After, and resumes periodic reads when visible", async () => {
  hidden = true;
  const fetchData = vi
    .fn()
    .mockRejectedValueOnce(
      new ApiError("Wait", 429, "RATE_LIMITED", undefined, 8_000),
    )
    .mockResolvedValue("scores");
  const board = renderHook(() => useQuery("/api/hidden", fetchData, 5_000));
  await advance();
  expect(board.result.current.error?.message).toBe("Wait");
  act(() => {
    board.result.current.retry();
  });
  await advance(7_999);
  expect(fetchData).toHaveBeenCalledTimes(1);
  await advance(1);
  expect(board.result.current.data).toBe("scores");
  await advance(20_000);
  expect(fetchData).toHaveBeenCalledTimes(2);

  hidden = false;
  act(() => {
    document.dispatchEvent(new Event("visibilitychange"));
  });
  await advance();
  expect(fetchData).toHaveBeenCalledTimes(3);
});

it("retries a failed one-shot read in the background without starting a poll", async () => {
  hidden = true;
  const fetchData = vi
    .fn()
    .mockRejectedValueOnce(new Error("unavailable"))
    .mockResolvedValue("recovered");
  const page = renderHook(() => useQuery("/api/hidden-one-shot", fetchData));
  await advance();
  expect(page.result.current.error?.message).toBe("unavailable");
  act(() => {
    page.result.current.retry();
  });
  await advance();
  expect(page.result.current.data).toBe("recovered");
  await advance(60_000);
  expect(fetchData).toHaveBeenCalledTimes(2);
});

it("times out a stalled poll, marks the board stale, then ignores the old result after recovering", async () => {
  const stalled = deferred<string>();
  const fetchData = vi
    .fn<(signal: AbortSignal) => Promise<string>>()
    .mockResolvedValueOnce("old scores")
    .mockReturnValueOnce(stalled.promise)
    .mockRejectedValueOnce(
      new ApiError("Wait", 503, "UNAVAILABLE", undefined, 30_000),
    )
    .mockResolvedValue("new scores");
  const board = renderHook(() => useQuery("/api/stalled", fetchData, 5_000));
  await advance(20_000);
  expect(fetchData.mock.calls[1]?.[0].aborted).toBe(true);
  expect(board.result.current.error?.message).toMatch(/too long/);
  await advance(15_000);
  expect(board.result.current).toMatchObject({
    data: "old scores",
    stale: true,
  });
  act(() => {
    board.result.current.retry();
  });
  await advance(20_000);
  expect(board.result.current).toMatchObject({
    data: "new scores",
    stale: false,
  });
  expect(board.result.current.error).toBeUndefined();
  await act(async () => {
    stalled.resolve("late scores");
    await stalled.promise;
  });
  expect(board.result.current.data).toBe("new scores");
});

it("ignores reads aborted on final unsubscribe even after another subscriber loads the same key", async () => {
  const pending = deferred<string>();
  const fetchData = vi
    .fn<(signal: AbortSignal) => Promise<string>>()
    .mockReturnValueOnce(pending.promise)
    .mockResolvedValueOnce("current");
  const first = renderHook(() => useQuery("/api/abort-read", fetchData));
  const second = renderHook(() => useQuery("/api/abort-read", fetchData));
  await advance();
  const signal = fetchData.mock.calls[0]?.[0];
  if (!signal)
    throw new Error("Expected an abort signal on the initial request.");
  first.unmount();
  expect(signal.aborted).toBe(false);
  second.unmount();
  expect(signal.aborted).toBe(true);

  const remount = renderHook(() => useQuery("/api/abort-read", fetchData));
  await advance();
  await act(async () => {
    pending.resolve("aborted");
    await pending.promise;
  });
  expect(remount.result.current.data).toBe("current");
});

it("does not start work or retain a snapshot for a render without a subscriber", async () => {
  const fetchData = vi.fn().mockResolvedValue("first client read");
  function Board() {
    return useQuery<string>("/api/render-only", fetchData).data ?? "waiting";
  }
  const before = retainedQueryCount();
  expect(renderToString(<Board />)).toBe("waiting");
  expect(retainedQueryCount()).toBe(before);
  expect(fetchData).not.toHaveBeenCalled();
  expect(vi.getTimerCount()).toBe(0);
  const board = renderHook(() =>
    useQuery<string>("/api/render-only", fetchData),
  );
  expect(board.result.current.data).toBeUndefined();
  await advance();
  expect(fetchData).toHaveBeenCalledTimes(1);
  expect(board.result.current.data).toBe("first client read");
});

it.each(["overview", "/api/admin/overview"])(
  "isolates and cancels each private subscription to %s",
  async (key) => {
    const pending = deferred<string>();
    const load = vi
      .fn<(signal: AbortSignal) => Promise<string>>()
      .mockReturnValue(pending.promise);
    const first = renderHook(() => useQuery(key, load, 5000));
    const second = renderHook(() =>
      useQuery(key, () => Promise.resolve("other"), 5000),
    );
    await advance();
    expect(first.result.current.loading).toBe(true);
    expect(second.result.current).toMatchObject({
      loading: false,
      data: "other",
    });
    first.unmount();
    expect(load.mock.calls[0]?.[0].aborted).toBe(true);
    second.unmount();
    expect(vi.getTimerCount()).toBe(0);
    const fresh = renderHook(() => useQuery(key, () => Promise.resolve("new")));
    expect(fresh.result.current.data).toBeUndefined();
    await advance();
    expect(fresh.result.current.data).toBe("new");
  },
);

it("reports team loading, flags a failed one-shot revalidation and clears it on retry", async () => {
  const teams = deferred<string>();
  const load = vi
    .fn()
    .mockReturnValueOnce(teams.promise)
    .mockRejectedValueOnce(new Error("offline"))
    .mockResolvedValue("new");
  const first = renderHook(() => useQuery("/api/teams", load));
  await advance();
  expect(first.result.current.loading).toBe(true);
  await act(() => {
    teams.resolve("old");
    return teams.promise;
  });
  expect(first.result.current.loading).toBe(false);
  first.unmount();
  const next = renderHook(() => useQuery("/api/teams", load));
  await advance();
  expect(next.result.current).toMatchObject({
    data: "old",
    stale: true,
    loading: false,
  });
  act(() => {
    next.result.current.retry();
  });
  await advance(60_000);
  expect(next.result.current).toMatchObject({ data: "new", stale: false });
  expect(load).toHaveBeenCalledTimes(3);
});

it("drops a removed result immediately and skips unchanged successful renders", async () => {
  const data = { score: 108 };
  const load = vi
    .fn()
    .mockResolvedValueOnce(data)
    .mockResolvedValueOnce(data)
    .mockRejectedValueOnce(new ApiError("Removed", 404, "NOT_FOUND"))
    .mockResolvedValue(data);
  let renders = 0;
  const game = renderHook(() => {
    renders++;
    return useQuery("/api/games/7", load, 5000);
  });
  await advance();
  const initial = renders;
  await advance(5000);
  expect(renders).toBe(initial);
  await advance(5000);
  expect(game.result.current.data).toBeUndefined();
  expect(game.result.current.error?.message).toBe("Removed");
  await advance(5000);
  expect(game.result.current.data).toBe(data);
  expect(game.result.current.error).toBeUndefined();
});

it("keeps a retry deadline longer than data retention and adds jitter after it", async () => {
  vi.mocked(Math.random).mockReturnValue(0.5);
  const load = vi
    .fn()
    .mockRejectedValueOnce(
      new ApiError("Wait", 429, "RATE_LIMITED", undefined, 60_000),
    )
    .mockResolvedValue("ok");
  const page = renderHook(() => useQuery("/api/cooldown", load));
  await advance();
  page.unmount();
  await advance(31_000);
  renderHook(() => useQuery("/api/cooldown", load));
  await advance(29_249);
  expect(load).toHaveBeenCalledTimes(1);
  await advance(1);
  expect(load).toHaveBeenCalledTimes(2);
});

it("staggers recurring and overdue projector reads without restarting on a brief tab switch", async () => {
  const start = Date.now();
  const events: string[] = [];
  for (const key of ["status", "draft"]) {
    renderHook(() =>
      useQuery(
        "/api/" + key,
        () => Promise.resolve(events.push(key + String(Date.now() - start))),
        5000,
        key === "status" ? 2500 : 5000,
      ),
    );
  }
  const visibility = (value: boolean) => {
    hidden = value;
    act(() => {
      document.dispatchEvent(new Event("visibilitychange"));
    });
  };
  await advance(1000);
  visibility(true);
  await advance(1000);
  visibility(false);
  await advance(8500);
  expect(events).toEqual([
    "status0",
    "draft0",
    "status2500",
    "draft5000",
    "status7500",
    "draft10000",
  ]);
  visibility(true);
  await advance(10_000);
  visibility(false);
  await advance(5000);
  expect(events.slice(6)).toEqual([
    "status20500",
    "draft20500",
    "status23000",
    "draft25500",
  ]);
});
