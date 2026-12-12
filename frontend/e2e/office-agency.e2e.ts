import { expect } from "@playwright/test";
import {
  button,
  confirm,
  officeResponse,
  panel,
  publicRead,
  shot,
  officeToken,
} from "./office";
import { seedSeason, test, unlock } from "./scenario";
import type { FreeAgent, Write } from "../src/api/types";

test.use({
  seed: {
    apply: (db) => {
      seedSeason(db, "FREE_AGENCY");
    },
  },
});

test("publishes restrictions, preserves drafts and resets a reopened listing without resetting attempts", async ({
  page,
}) => {
  await unlock(page, "/office/free-agency");
  await button(page, "Announce a free agent").click();
  const note = "https://example.org/" + "x".repeat(500);
  const publish = async (team: string) => {
    await page.getByLabel("Search eligible players").fill("lo");
    await page
      .getByRole("combobox", { name: "Player" })
      .selectOption("lonzo-ball");
    await page
      .getByRole("combobox", { name: "Add an eligible team" })
      .selectOption(team);
    await page.getByLabel("Public listing note").fill(note);
    await button(page, "Publish listing").click();
    const dialog = page.getByRole("dialog");
    await expect(dialog).toContainText(team);
    await expect(dialog).toContainText(note);
    return officeResponse<Write<FreeAgent>>(
      page,
      "/free-agents",
      () => confirm(page, "Publish listing"),
      { status: 201 },
    );
  };
  const first = await publish("SEA");
  const route = "/free-agents/" + String(first.data.id);
  const card = panel(page, "Lonzo Ball");
  const team = card.getByRole("combobox", { name: "Team" });
  await team.selectOption("SEA");
  await card.getByLabel("Bid salary").fill("1");
  await card.getByLabel("Bid note").fill("Private " + "y".repeat(500));
  await officeResponse(
    page,
    route + "/bids",
    () => button(card, "Record bid").click(),
    { status: 201 },
  );
  await expect(card.getByText("Highest valid")).toBeVisible();
  const listings = await publicRead<{ freeAgents: FreeAgent[] }>(
    page,
    page.url(),
    "/api/free-agents",
  );
  expect(listings.freeAgents[0]).toMatchObject({
    notes: note,
    allowedTeams: ["SEA"],
  });
  expect(JSON.stringify(listings)).not.toContain("Private");
  expect(listings.freeAgents[0]).not.toHaveProperty("attemptsUsed");
  for (const width of [360, 640, 768, 1280]) {
    await page.setViewportSize({ width, height: 900 });
    await card.scrollIntoViewIfNeeded();
    expect(
      await page.evaluate(() => document.documentElement.scrollWidth),
    ).toBeLessThanOrEqual(width);
    await shot(page, "bids-" + String(width));
  }
  await card.getByLabel("Bid salary").fill("2");
  await expect(button(card, "Record bid")).toBeDisabled();
  await expect(
    card.getByText("A higher competing offer is required before a rebid."),
  ).toBeVisible();
  await card.getByLabel("Decision reason").fill("Withdraw pending offers");
  await button(card, "Close without signing").click();
  const dialog = page.getByRole("dialog");
  await expect(dialog).toContainText("Lonzo Ball");
  await expect(dialog).toContainText("1 pending bid");
  await expect(dialog).toContainText("Withdraw pending offers");
  await shot(page, "close");
  await officeResponse(page, route + "/close", () =>
    confirm(page, "Close listing"),
  );
  await expect(
    card.getByText("Withdrawn", { exact: true }).first(),
  ).toBeVisible();
  const second = await publish("SEA");
  expect(second.data.id).toBe(first.data.id);
  await expect(card.getByText("Bids · round 2")).toBeVisible();
  await expect(card.getByLabel("Decision reason")).toHaveValue("");
  await expect(card.getByLabel("Bid salary")).toHaveValue("");
  await expect(team).toHaveValue("");
  await team.selectOption("SEA");
  await expect(card.getByText("SEA has 1 bid left this season.")).toBeVisible();
  const headers = { Authorization: "Bearer " + officeToken() };
  for (const suffix of ["bids", "close"]) {
    const data =
      suffix === "close"
        ? { expectedBidRound: 1 }
        : { expectedBidRound: 1, team: "SEA", salaryCost: 2 };
    expect(
      (
        await page.request.post("/api/admin" + route + "/" + suffix, {
          headers,
          data,
        })
      ).status(),
    ).toBe(409);
  }
});

test("keeps an announcement intact when the Office refresh fails", async ({
  page,
}) => {
  await unlock(page, "/office/free-agency");
  await button(page, "Announce a free agent").click();
  const notes = page.getByLabel("Public listing note");
  await notes.fill("Return to this draft");
  await page.route(
    "**/api/admin/overview",
    (route) => route.fulfill({ status: 503, json: {} }),
    { times: 1 },
  );
  await page.evaluate(() =>
    document.dispatchEvent(new Event("visibilitychange")),
  );
  await expect(notes).toBeDisabled();
  await expect(
    page.getByText("Free-agent negotiations are closed."),
  ).toHaveCount(0);
  await button(page, "Retry").click();
  await expect(notes).toBeEnabled();
  await expect(notes).toHaveValue("Return to this draft");
});

test("refreshes both the candidate picker and listings after another operator publishes", async ({
  page,
}) => {
  await unlock(page, "/office/free-agency");
  await button(page, "Announce a free agent").click();
  await page.getByLabel("Search eligible players").fill("lonzo");
  await page
    .getByRole("combobox", { name: "Player" })
    .selectOption("lonzo-ball");
  const notes = page.getByLabel("Public listing note");
  await notes.fill("Retain this draft");
  const result = await page.request.post("/api/admin/free-agents", {
    headers: { Authorization: "Bearer " + officeToken() },
    data: { playerSlug: "lonzo-ball", allowedTeams: [] },
  });
  expect(result.status()).toBe(201);
  await page.evaluate(() =>
    document.dispatchEvent(new Event("visibilitychange")),
  );
  await expect(panel(page, "Lonzo Ball")).toBeVisible();
  await expect(page.getByText(/No eligible players matched/)).toBeVisible();
  await expect(notes).toHaveValue("Retain this draft");
  await expect(button(page, "Publish listing")).toBeDisabled();
});

test.describe("offseason eligibility", () => {
  test.use({
    seed: {
      apply: (db) => {
        seedSeason(db, "OFFSEASON");
      },
    },
  });

  test("replaces a listing before opening bids", async ({ page }) => {
    await unlock(page, "/office/free-agency");
    await button(page, "Announce or replace a free-agent listing").click();
    const card = panel(page, "Lonzo Ball");
    for (const team of ["SEA", "LVJ"]) {
      await page.getByLabel("Search eligible players").fill("lonzo");
      await page
        .getByRole("combobox", { name: "Player" })
        .selectOption("lonzo-ball");
      await page
        .getByRole("combobox", { name: "Add an eligible team" })
        .selectOption(team);
      await button(page, "Publish listing").click();
      const { data } = await officeResponse<Write<FreeAgent>>(
        page,
        "/free-agents",
        () => confirm(page, "Publish listing"),
        { status: 201 },
      );
      expect(data.allowedTeams).toEqual([team]);
      await expect(card.getByRole("link").first()).toContainText(team);
      await expect(card.getByLabel("Bid salary")).toHaveCount(0);
    }
    await expect(card.getByText("Bids · round 2")).toBeVisible();
    await shot(page, "offseason-listing");
  });
});
