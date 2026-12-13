import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
} from "@testing-library/react";
import { afterEach, beforeEach, expect, it, vi } from "vitest";
import { api } from "../api/client";
import { useQuery } from "../api/use-query";
import { QueryView } from "./query-view";
import { StatusProvider } from "./status";
import { projectorPoll, publicPoll } from "./polling";

beforeEach(() => {
  vi.useFakeTimers();
  vi.spyOn(Math, "random").mockReturnValue(0);
  vi.spyOn(document, "hidden", "get").mockReturnValue(false);
});

afterEach(async () => {
  cleanup();
  await vi.runOnlyPendingTimersAsync();
  vi.useRealTimers();
});

function advance(ms = 0) {
  return act(() => vi.advanceTimersByTimeAsync(ms));
}

function Board({
  load,
  interval,
}: {
  load: () => Promise<string>;
  interval?: number;
}) {
  const query = useQuery("/api/board", load, interval);
  return <QueryView query={query}>{(text) => <p>{text}</p>}</QueryView>;
}

async function retry() {
  fireEvent.click(screen.getByRole("button", { name: "Retry" }));
  await advance();
}

it("keeps a failed one-shot refresh visible with a retry alongside retained data", async () => {
  const load = vi
    .fn()
    .mockResolvedValueOnce("Old")
    .mockRejectedValueOnce(new Error("offline"))
    .mockResolvedValue("New");
  const page = render(<Board load={load} />);
  expect(screen.getByText("Loading")).toBeTruthy();
  await advance();
  page.unmount();
  render(<Board load={load} />);
  await advance();
  expect(screen.getByText("Old")).toBeTruthy();
  expect(screen.getByRole("status").textContent).toMatch(
    /Showing the last available data/,
  );
  await retry();
  expect(screen.getByText("New")).toBeTruthy();
  expect(screen.queryByRole("status")).toBeNull();
  expect(load).toHaveBeenCalledTimes(3);
});

it("retries an initial error and waits thirty seconds before reporting a polling failure", async () => {
  const load = vi
    .fn()
    .mockRejectedValueOnce(new Error("offline"))
    .mockResolvedValueOnce("Old")
    .mockRejectedValue(new Error("offline"));
  render(<Board load={load} interval={publicPoll} />);
  await advance();
  expect(screen.getByRole("alert").textContent).toContain("offline");
  await retry();
  await advance(publicPoll + 29_999);
  expect(screen.getByText("Old")).toBeTruthy();
  expect(screen.queryByRole("status")).toBeNull();
  await advance(1);
  expect(screen.getByRole("status").textContent).toMatch(/Updates interrupted/);
  load.mockResolvedValue("New");
  await retry();
  expect(screen.getByText("New")).toBeTruthy();
  expect(screen.queryByRole("button")).toBeNull();
});

const status = {
  seasonYear: 2026,
  phase: "PLAYOFFS",
  simDay: 176,
  popularity: 55,
  tradeDeadlinePassed: true,
} as const;

it("recovers the compact status strip after initial and polling errors", async () => {
  const offline = new Error("offline");
  const load = vi
    .spyOn(api, "status")
    .mockRejectedValueOnce(offline)
    .mockResolvedValueOnce(status)
    .mockRejectedValue(offline);
  render(<StatusProvider>League</StatusProvider>);
  expect(screen.getByText("Loading league status")).toBeTruthy();
  await advance();
  expect(screen.getByRole("alert").textContent).toBe(
    "League status unavailable",
  );
  await retry();
  await advance(publicPoll + 29_999);
  expect(screen.queryByRole("status")).toBeNull();
  await advance(1);
  expect(screen.getByText("Day 176")).toBeTruthy();
  expect(screen.getByRole("status").textContent).toBe("Updates interrupted");
  load.mockResolvedValue({ ...status, simDay: 177 });
  await retry();
  expect(screen.getByText("Day 177")).toBeTruthy();
  expect(screen.queryByRole("status")).toBeNull();
});

it("loads the projector immediately and staggers subsequent refreshes after mount and resume", async () => {
  const strip = vi.spyOn(api, "status").mockResolvedValue(status);
  const board = vi.fn().mockResolvedValue("Board");
  render(
    <StatusProvider projector>
      <Board load={board} interval={projectorPoll} />
    </StatusProvider>,
  );
  for (const start of ["mount", "resume"]) {
    if (start === "resume") {
      const hidden = vi.spyOn(document, "hidden", "get").mockReturnValue(true);
      document.dispatchEvent(new Event("visibilitychange"));
      await advance(10_000);
      expect(strip).toHaveBeenCalledTimes(3);
      expect(board).toHaveBeenCalledTimes(3);
      hidden.mockReturnValue(false);
      strip.mockClear();
      board.mockClear();
      document.dispatchEvent(new Event("visibilitychange"));
    }
    await advance();
    expect(strip).toHaveBeenCalledTimes(1);
    expect(board).toHaveBeenCalledTimes(1);
    for (let round = 2; round <= 3; round++) {
      await advance(2500);
      expect(strip).toHaveBeenCalledTimes(round);
      expect(board).toHaveBeenCalledTimes(round - 1);
      await advance(2500);
      expect(strip).toHaveBeenCalledTimes(round);
      expect(board).toHaveBeenCalledTimes(round);
    }
  }
});
