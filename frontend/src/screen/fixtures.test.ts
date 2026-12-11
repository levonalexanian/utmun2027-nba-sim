import { afterEach, expect, it, vi } from "vitest";
import type { Schedule, Status } from "../api/types";

afterEach(() => vi.unstubAllEnvs());

it("records the released games from the active playoff day", async () => {
  vi.stubEnv("VITE_FIXTURE_PHASE", "playoffs");
  const { mockTransport } = await import("../api/mock");
  const status = await mockTransport<Status>("/status");
  const schedule = await mockTransport<Schedule>("/schedule", { query: { limit: 32 } });

  expect(status.phase).toBe("PLAYOFFS");
  expect(schedule.day).toBe(status.simDay);
  expect(schedule.games.length).toBeGreaterThan(0);
  expect(schedule.games.every((game) => game.stage === "PLAYOFFS" && game.revealed)).toBe(true);
});
