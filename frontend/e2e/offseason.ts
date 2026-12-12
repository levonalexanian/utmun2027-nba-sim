import { readFileSync } from "node:fs";
import { expect, test, type Page } from "@playwright/test";
import type { ApiProblem, Bid, Draft, Expansion, FreeAgent, Pick, Write } from "../src/api/types";
import { advance, button, confirm, exact, officeResponse, panel, phase, publicRead, shot } from "./office";

const openingRosters = new Map<string, string[]>();
for (const row of readFileSync(new URL("../../prisma/seed/opening-rosters.tsv", import.meta.url), "utf8").trim().split("\n").slice(1)) {
  const [team, slug] = row.split("\t");
  const roster = openingRosters.get(team!) ?? [];
  roster.push(slug!);
  openingRosters.set(team!, roster);
}

export async function expansion(office: Page, delegate: Page) {
  await office.goto("/office/expansion");
  const teams = office.getByLabel("Existing team");
  await expect(teams.locator("option")).toHaveCount(31);
  const abbreviations = (await teams.locator("option").evaluateAll((options: HTMLOptionElement[]) =>
    options.map(({ value }) => value))).filter(Boolean);
  await expect(button(office, "Toss coin")).toBeDisabled();

  const protectedPlayers = new Set<string>();
  const expectedProtections = abbreviations.map((team) => ({ team, playerSlugs: openingRosters.get(team)!.slice(0, 8) }));
  for (const team of abbreviations) {
    await teams.selectOption(team);
    const choices = panel(office, "Protections").getByRole("checkbox");
    await expect(choices).toHaveCount(15);
    for (let index = 0; index < 8; index++) await choices.nth(index).check();
    await expect(choices.nth(8)).toBeDisabled();
    const { data } = await officeResponse<Write<Expansion>>(office, "/expansion/protections/" + team,
      () => button(office, "Save protected eight").click(), { method: "PUT" });
    const protection = data.protections.find((entry) => entry.team === team)!;
    expect([...protection.playerSlugs].sort()).toEqual([...openingRosters.get(team)!.slice(0, 8)].sort());
    protection.playerSlugs.forEach((slug) => protectedPlayers.add(slug));
  }
  await expect(teams.getByRole("option", { name: /8\/8/ })).toHaveCount(30);
  await button(office, "Lock protections").click();
  const locked = await officeResponse<Write<Expansion>>(office, "/expansion/lock", () => confirm(office, "Lock protections"));
  const sorted = (items: Expansion["protections"]) => items.map(({ team, playerSlugs }) => [team, [...playerSlugs].sort()]).sort();
  expect(sorted(locked.data.protections)).toEqual(sorted(expectedProtections));
  expect(protectedPlayers.size).toBe(240);
  await expect(panel(office, "Protections").getByRole("checkbox", { checked: true })).toHaveCount(8);
  await expect(panel(office, "Protections").getByRole("checkbox", { checked: true }).first()).toBeDisabled();

  await button(office, "Toss coin").click();
  const { data: draw } = await officeResponse<Write<Expansion>>(office, "/expansion/coin-toss", () => confirm(office, "Toss coin"));
  expect(["SEA", "LVJ"]).toContain(draw.firstTeam);
  const draftOrder = [draw.firstTeam!, draw.firstTeam === "SEA" ? "LVJ" : "SEA"];
  const search = office.getByRole("searchbox", { name: "Search available players" });
  for (const name of ["Cam Christie", "Cameron Christie"]) {
    await search.fill(name);
    await expect(panel(office, "Available pool").getByRole("button", { name: /LAC Cam Christie/ })).toBeEnabled();
  }
  let board = draw;
  for (const [index, source] of abbreviations.slice().sort().slice(0, 24).entries()) {
    await test.step(`2026 expansion selection ${index + 1} from ${source}`, async () => {
      const destination = draftOrder[index % 2]!;
      await expect(office.getByText(destination + " on the clock", exact)).toBeVisible();
      const slug = openingRosters.get(source)![8]!;
      const available = board.available.find((player) => player.slug === slug)!;
      expect(available.team).toBe(source);
      await search.fill(available.name);
      const selection = button(panel(office, "Available pool"), `${source} ${available.name} ${available.salaryCost} cost`);
      async function choose() {
        await selection.click();
        const { data } = await officeResponse<Write<Expansion>>(office, "/expansion/picks",
          () => confirm(office, "Confirm pick"), { status: 201 });
        expect(data.picks.at(-1)).toMatchObject({ pickNumber: index + 1, fromTeam: source, toTeam: destination, playerSlug: slug });
        return data;
      }
      board = await choose();
      expect(protectedPlayers.has(slug)).toBe(false);
      await expect(selection).toHaveCount(0);
      if (index === 0) {
        await button(office, "Undo last pick").click();
        const { data: undone } = await officeResponse<Write<Expansion>>(office, "/expansion/picks/undo", () => confirm(office, "Undo pick"));
        expect(undone.onTheClock).toBe(destination);
        expect(undone.available).toContainEqual(available);
        await expect(selection).toBeVisible();
        await delegate.goto("/teams/" + source);
        await expect(panel(delegate, "Roster").getByRole("link", { name: available.name, ...exact })).toBeVisible();
        board = await choose();
      }
    });
  }
  expect(new Set(board.picks.map(({ fromTeam }) => fromTeam)).size).toBe(24);
  await expect(office.getByText("Draft complete", exact)).toBeVisible();
  await shot(office, "01-expansion-complete");
  for (const team of ["SEA", "LVJ"]) {
    const picks = board.picks.filter(({ toTeam }) => toTeam === team);
    expect(picks).toHaveLength(12);
    await delegate.goto("/teams/" + team);
    await phase(delegate, 2026, "Expansion draft");
    for (const pick of picks) {
      await expect(panel(delegate, "Roster").getByRole("link", { name: pick.playerName, ...exact })).toBeVisible();
    }
  }
  await shot(delegate, "02-expansion-delegate-roster");
}

export async function draft(office: Page, delegate: Page, projector: Page, year: number) {
  let board = await officeResponse<Draft>(office, "/draft", () => office.goto("/office/draft"), { method: "GET" });
  if (year === 2026) {
    for (const [label, number] of Object.entries({ "SEA · Round 1": 16, "LVJ · Round 1": 24, "SEA · Round 2": 48, "LVJ · Round 2": 56 })) {
      await office.getByLabel(label).fill(String(number));
    }
    await button(office, "Save pick order").click();
    const result = await officeResponse<Write<Draft>>(office, "/draft/order",
      () => confirm(office, "Save pick order"), { method: "PUT" });
    board = result.data;
    expect(board.picks).toEqual(expect.arrayContaining([
      expect.objectContaining({ originalTeam: "SEA", pickNumber: 16 }),
      expect.objectContaining({ originalTeam: "LVJ", pickNumber: 24 }),
      expect.objectContaining({ originalTeam: "SEA", pickNumber: 48 }),
      expect.objectContaining({ originalTeam: "LVJ", pickNumber: 56 }),
    ]));
  }
  await projector.goto("/screen/draft");
  await expect(projector.getByText("Pick 1 · Round 1", exact)).toBeVisible();
  const picker = panel(office, "Prospect selection");
  const choose = picker.getByRole("button", { pressed: false, name: /^#\d+ / }).first();
  const names = new Set<string>();
  for (let number = 1; number <= 64; number++) {
    await test.step(`${year} rookie selection ${number}`, async () => {
      const clock = picker.getByText(new RegExp("on the clock · Pick " + number + "$"));
      await expect(clock).toBeVisible();
      const pick = board.picks.find(({ pickNumber }) => pickNumber === number);
      if (pick?.status === "UNRESOLVED") {
        await button(office, new RegExp("^Edit pick " + number + ",")).click();
        const editor = panel(office, "Resolve pick " + number);
        const owner = editor.getByRole("combobox", { name: "Owner", ...exact });
        if (!pick.ownerTeam) await owner.selectOption(pick.originalTeam);
        await editor.getByLabel("Reason").fill("Dais ruling for the conference exercise");
        await button(editor, "Resolve pick").click();
        await officeResponse<Write<Pick>>(office, `/draft/picks/${pick.id}`,
          () => confirm(office, "Resolve pick"), { method: "PATCH" });
      }
      const keyboardPick = year === 2026 && number === 1;
      const first = button(picker, "#1 AJ Dybantsa SF");
      await (keyboardPick ? first : choose).click();
      if (number === 1) await picker.getByLabel("Morale boost").check();
      if (keyboardPick) await first.press("Enter");
      else await button(picker, /^Select /).click();
      board = (await officeResponse<Write<Draft>>(office, `/draft/picks/${pick!.id}/select`,
        () => confirm(office, "Confirm pick"))).data;
      const selected = board.picks.find(({ pickNumber }) => pickNumber === number)!;
      expect(selected.status).toBe("USED");
      expect(selected.moraleBoost).toBe(number === 1);
      expect(selected.playerSlug).toBeTruthy();
      expect(names.has(selected.playerSlug!)).toBe(false);
      names.add(selected.playerSlug!);
      if (number === 1) {
        await expect(projector.getByText("Pick 2 · Round 1", exact)).toBeVisible();
        await expect(projector.getByText(selected.playerName!, exact)).toBeVisible();
        await shot(projector, year + "-draft-on-the-clock");
        if (keyboardPick) {
          expect(selected.playerSlug).toBe("aj-dybantsa");
          await delegate.goto("/draft");
          await expect(panel(delegate, "Round 1").getByRole("link", { name: "AJ Dybantsa", ...exact })).toBeVisible();
          await delegate.goto("/teams/" + selected.ownerTeam);
          await expect(panel(delegate, "Roster").getByRole("link", { name: "AJ Dybantsa", ...exact })).toBeVisible();
        }
      }
    });
  }
  expect(board.onTheClock).toBeNull();
  expect(board.picks.filter(({ status }) => status === "USED")).toHaveLength(64);
  expect(board.prospects.some(({ player }) => names.has(player.slug))).toBe(false);
  expect(names.size).toBe(64);
  await expect(projector.getByRole("heading", { name: "Draft complete" })).toBeVisible();
  await delegate.goto("/draft");
  for (const round of [1, 2]) {
    await expect(panel(delegate, "Round " + round).getByRole("link")).toHaveCount(32);
  }
  await shot(projector, year + "-draft-complete");
}

function expectLotteryDisclosure(draw: Draft, result: Draft, lowestRevealed: number) {
  expect(result.onTheClock).toBeNull();
  expect(result.lottery.revealedCount).toBe(17 - lowestRevealed);
  expect(result.lottery.slots).toEqual(draw.lottery.slots.filter(({ pickNumber }) => pickNumber >= lowestRevealed));
  const publishedPositions = new Map(result.picks.map(({ id, pickNumber }) => [id, pickNumber]));
  for (const pick of draw.picks) {
    const position = pick.pickNumber!;
    expect(publishedPositions.get(pick.id)).toBe(position < lowestRevealed ? null : position);
  }
}

export async function lottery(office: Page, delegate: Page, projector: Page, year: number) {
  await advance(office, year, "Draft lottery");
  await office.goto("/office/draft");
  await expect(office.getByRole("table", { name: "Lottery odds" }).locator("tbody tr")).toHaveCount(16);
  await button(office, "Run lottery").click();
  const { data: draw } = await officeResponse<Write<Draft>>(office, "/lottery/run", () => confirm(office, "Run lottery"));
  expect(draw.lottery.slots).toHaveLength(16);

  expectLotteryDisclosure(draw, await publicRead<Draft>(delegate, "/draft", "/api/draft"), 17);
  await expect(delegate.getByText("Lottery results are awaiting the first reveal.")).toBeVisible();
  await projector.goto("/screen/draft");
  await expect(projector.getByRole("heading", { name: "Awaiting reveal" })).toBeVisible();
  await shot(projector, year + "-lottery-hidden");

  for (let number = 16; number >= 1; number--) {
    await test.step(`${year} lottery reveals No. ${number}`, async () => {
      await projector.bringToFront();
      const trigger = button(office, new RegExp("^Reveal pick #" + number + " "));
      await expect(trigger).toBeEnabled();
      await officeResponse(office, "/lottery/reveal", async () => {
        if (number === 16) {
          await office.locator("body").evaluate((body) => { (body.ownerDocument.activeElement as HTMLElement)?.blur(); });
          await office.keyboard.press("Space");
        } else await trigger.click();
      });
      const revealed = await publicRead<Draft>(delegate, "/draft", "/api/draft");
      expectLotteryDisclosure(draw, revealed, number);
      await delegate.bringToFront();
      await delegate.evaluate(() => document.dispatchEvent(new Event("visibilitychange")));
      await expect(panel(delegate, "Lottery results").getByRole("listitem")).toHaveCount(17 - number);
      if (number === 16 || number === 8 || number === 1) {
        await projector.bringToFront();
        const label = projector.getByText("Lottery reveal · No. " + number, exact);
        await expect(label).toBeVisible();
        const slot = draw.lottery.slots.find(({ pickNumber }) => pickNumber === number)!;
        await expect(label.locator("..").getByText(slot.team, exact)).toBeVisible();
        if (number > 1) expect(revealed.lottery.slots.some(({ pickNumber }) => pickNumber === number - 1)).toBe(false);
        await shot(projector, year + "-lottery-reveal-" + number);
      }
    });
  }
  await advance(office, year, "Draft");
}

export async function freeAgency(office: Page, delegate: Page, year: number) {
  await advance(office, year, "Free agency");
  await office.goto("/office/free-agency");
  const name = year === 2027 ? "Lonzo Ball" : "Ben Simmons";
  const card = panel(office, name);
  const team = "SEA";
  const { freeAgents } = await publicRead<{ freeAgents: FreeAgent[] }>(delegate, "/free-agents", "/api/free-agents");
  const listed = freeAgents.find(({ player }) => player.name === name)!;
  expect(listed.allowedTeams).toEqual([]);
  const route = `/free-agents/${listed.id}`;
  const prepareBid = async (cost: number, notes = "", bidder = team) => {
    await card.getByRole("combobox", { name: "Team", ...exact }).selectOption(bidder);
    await card.getByLabel("Bid salary").fill(String(cost));
    await card.getByLabel("Bid note").fill(notes);
  };
  const postBid = () => button(card, "Record bid").click();
  for (const [index, cost] of [1, 3].entries()) {
    if (index === 1) {
      await prepareBid(2, "", "LVJ");
      await officeResponse<Write<Bid>>(office, route + "/bids", postBid, { status: 201 });
    }
    await prepareBid(cost);
    const { data } = await officeResponse<Write<Bid>>(office, route + "/bids", postBid, { status: 201 });
    expect(data).toMatchObject({ team, attempt: index + 1, salaryCost: cost });
  }
  await prepareBid(3, "Keep the rejected offer visible");
  await expect(button(card, "Record bid")).toBeDisabled();
  const third = await office.request.post("/api/admin" + route + "/bids", {
    headers: { Authorization: "Bearer " + process.env.E2E_ADMIN_TOKEN },
    data: { team, expectedBidRound: 1, salaryCost: 3, notes: "Keep the rejected offer visible" },
  });
  expect(third.status()).toBe(409);
  const { error } = await third.json() as { error: ApiProblem };
  expect(error).toMatchObject({ code: "BID_LIMIT", message: "This team already used both bids for this player." });
  await expect(card.getByRole("alert")).toContainText(error.message);
  await expect(card.getByLabel("Bid salary")).toHaveValue("3");
  await expect(card.getByLabel("Bid note")).toHaveValue("Keep the rejected offer visible");
  await expect(card.getByRole("table").locator("tbody tr")).toHaveText([/SEA.*1.*1/, /LVJ.*1.*2/, /SEA.*2.*3/]);

  const publicListings = await publicRead<{ freeAgents: FreeAgent[] }>(delegate, "/free-agents", "/api/free-agents");
  const current = publicListings.freeAgents.find(({ id }) => id === listed.id);
  expect(current).toMatchObject({ status: "AVAILABLE", salaryCost: null, signedTeam: null });
  expect(current).not.toHaveProperty("bids");
  await expect(delegate.getByRole("heading", { name: /Free agents/i })).toBeVisible();
  await expect(delegate.getByRole("table", { name: /bid/i })).toHaveCount(0);
  await shot(office, year + "-free-agency-bids");

  const winner = card.getByRole("row").filter({ hasText: "Highest valid" });
  await button(winner, "Award").click();
  await officeResponse(office, route + "/award", () => confirm(office, "Award bid"));
  await expect(card.getByText("Signed at 3 cost")).toBeVisible();
  const signed = await publicRead<{ freeAgents: FreeAgent[] }>(delegate, "/free-agents", "/api/free-agents");
  expect(signed.freeAgents.find(({ id }) => id === listed.id)).toMatchObject({
    status: "SIGNED", signedTeam: team, salaryCost: 3,
  });
  await delegate.goto("/teams/" + team);
  await expect(panel(delegate, "Roster").getByRole("link", { name, ...exact })).toBeVisible();
  await shot(delegate, year + "-free-agency-signing");
}
