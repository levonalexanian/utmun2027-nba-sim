import { expect } from "@playwright/test";
import type { Game, Overview } from "../src/api/types";
import { button, confirm, shot } from "./office";
import { test, unlock } from "./scenario";
import type { SimulationSelection } from "../src/api/types";

test("binds the preview to a playoff series, refreshes stale plans and releases a prefix", async ({
  page,
}) => {
  const games = [1, 2, 3, 4].map((id): Game => ({
    id,
    seasonYear: 2026,
    seriesId: id,
    seriesGameNumber: 1,
    overtimePeriods: 0,
    playInSlot: null,
    day: 171 + id,
    stage: "PLAYOFFS",
    status: id < 3 ? "FINAL" : "SCHEDULED",
    awayTeam: id === 4 ? "BOS" : "TOR",
    homeTeam: id === 4 ? "LAL" : "PHI",
    revealed: false,
    awayScore: id < 3 ? 99 : null,
    homeScore: id < 3 ? 98 : null,
  }));
  let version = "first";
  let launch: unknown;
  let released: unknown;
  const overview: Overview = {
    status: {
      seasonYear: 2026,
      phase: "PLAYOFFS",
      simDay: 173,
      popularity: 50,
      tradeDeadlinePassed: true,
    },
    pendingTrades: 0,
    pendingBids: 0,
    lastSimulation: null,
    audit: [],
  };
  await page.route("**/admin/overview", (route) =>
    route.fulfill({ json: overview }),
  );
  await page.route("**/admin/playoffs", (route) =>
    route.fulfill({ json: { seasonYear: 2026, games } }),
  );
  await page.route("**/admin/simulate/preview", (route) => {
    const { mode, seriesId } = route
      .request()
      .postDataJSON() as SimulationSelection;
    return route.fulfill({
      json: {
        mode,
        fromDay: 175,
        toDay: 187,
        gameCount: seriesId === 4 ? 7 : 1,
        upperBound: true,
        planVersion: version,
      },
    });
  });
  await page.route("**/admin/simulate", (route) => {
    launch = route.request().postDataJSON();
    return route.fulfill({
      status: 409,
      json: {
        error: {
          code: "SIMULATION_PLAN_STALE",
          message: "Plan changed.",
          details: null,
        },
      },
    });
  });
  await page.route("**/admin/playoffs/reveal", (route) => {
    released = route.request().postDataJSON();
    const [first] = games;
    if (!first)
      throw new Error("Expected the first playoff game before release.");
    first.revealed = true;
    return route.fulfill({
      json: { data: { revealedGameIds: [1] }, auditId: 14, undoable: true },
    });
  });
  await unlock(page, "/office/simulate");
  await button(page, "Finish series").click();
  const series = page.getByRole("combobox", { name: "Series" });
  await series.selectOption("4");
  const start = button(page, "Start simulation");
  await expect(start).toHaveAccessibleDescription(
    /7 games at most.*BOS \/ LAL/,
  );
  await start.click();
  await expect(page.getByRole("dialog")).toContainText("BOS / LAL");
  await shot(page, "series");
  version = "second";
  const refresh = page.waitForResponse("**/simulate/preview");
  await confirm(page, "Simulate");
  await expect(page.getByRole("alert")).toContainText("Plan changed.");
  expect(launch).toEqual({
    mode: "FINISH_SERIES",
    confirmed: true,
    seriesId: 4,
    planVersion: "first",
  });
  await refresh;
  games.pop();
  await expect(series).toHaveValue("missing");
  await expect(start).toBeDisabled();
  await series.selectOption("3");
  await expect(start).toBeEnabled();
  await button(page, "Reveal next game").click();
  await expect(page.getByRole("dialog")).toContainText("1 game from day 172");
  await shot(page, "release");
  await confirm(page, "Reveal results");
  await expect(button(page, "Reveal 1 game")).toBeVisible();
  expect(released).toEqual({ gameIds: [1] });
});
