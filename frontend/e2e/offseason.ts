import { expect, type Page } from "@playwright/test";
import type { Bid, Draft, Expansion, FreeAgent, Pick, Write } from "../src/api/types";
import { advance, button, confirm, exact, officeResponse, panel, phase, publicRead, shot } from "./office";

export async function expansion(office: Page, delegate: Page) {
  await office.goto("/office/expansion");
  const teams = office.getByLabel("Existing team");
  await expect(teams.locator("option")).toHaveCount(31);
  const abbreviations = (await teams.locator("option").evaluateAll((options: HTMLOptionElement[]) =>
    options.map(({ value }) => value))).filter(Boolean);
  await expect(button(office, "Toss coin")).toBeDisabled();

  const protectedPlayers = new Set<string>();
  for (const team of abbreviations) {
    await teams.selectOption(team);
    const choices = panel(office, "Protections").getByRole("checkbox");
    await expect(choices).toHaveCount(15);
    for (let index = 0; index < 8; index++) await choices.nth(index).check();
    await expect(choices.nth(8)).toBeDisabled();
    const { data } = await officeResponse<Write<Expansion>>(office, "/expansion/protections/" + team,
      () => button(office, "Save protected eight").click(), { method: "PUT" });
    const protection = data.protections.find((entry) => entry.team === team)!;
    expect(protection.playerSlugs).toHaveLength(8);
    protection.playerSlugs.forEach((slug) => protectedPlayers.add(slug));
  }
  await expect(teams.getByRole("option", { name: /8\/8/ })).toHaveCount(30);
  await button(office, "Lock protections").click();
  await officeResponse(office, "/expansion/lock", () => confirm(office, "Lock protections"));
  await expect(panel(office, "Protections").getByRole("checkbox", { checked: true })).toHaveCount(8);
  await expect(panel(office, "Protections").getByRole("checkbox", { checked: true }).first()).toBeDisabled();

  await button(office, "Toss coin").click();
  const { data: draw } = await officeResponse<Write<Expansion>>(office, "/expansion/coin-toss", () => confirm(office, "Toss coin"));
  expect(["SEA", "LVJ"]).toContain(draw.firstTeam);
  const draftOrder = [draw.firstTeam!, draw.firstTeam === "SEA" ? "LVJ" : "SEA"];
  const fromTeams = new Set<string>();
  let board = draw;
  for (let index = 0; index < 24; index++) {
    const destination = draftOrder[index % 2]!;
    await expect(office.getByText(destination + " on the clock", exact)).toBeVisible();
    const source = abbreviations[index]!;
    const search = office.getByRole("searchbox", { name: "Search available players" });
    await search.fill(source);
    const selection = panel(office, "Available pool").getByRole("button", { name: new RegExp("^" + source + " ") }).first();
    await selection.click();
    board = (await officeResponse<Write<Expansion>>(office, "/expansion/picks", () => confirm(office, "Confirm pick"))).data;
    const pick = board.picks.at(-1)!;
    expect(pick).toMatchObject({ pickNumber: index + 1, fromTeam: source, toTeam: destination });
    expect(protectedPlayers.has(pick.playerSlug)).toBe(false);
    expect(fromTeams.has(source)).toBe(false);
    fromTeams.add(source);
    await expect(selection).toHaveCount(0);
  }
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
      await officeResponse<Write<Pick>>(office, /^\/draft\/picks\/\d+$/,
        () => confirm(office, "Resolve pick"), { method: "PATCH" });
    }
    await choose.click();
    if (number === 1) await picker.getByLabel("Morale boost").check();
    await button(picker, /^Select /).click();
    board = (await officeResponse<Write<Draft>>(office, /^\/draft\/picks\/\d+\/select$/,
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
    }
  }
  expect(board.onTheClock).toBeNull();
  expect(board.prospects).toHaveLength(0);
  expect(names.size).toBe(64);
  await expect(projector.getByRole("heading", { name: "Draft complete" })).toBeVisible();
  await delegate.goto("/draft");
  for (const round of [1, 2]) {
    await expect(panel(delegate, "Round " + round).getByRole("link")).toHaveCount(32);
  }
  await shot(projector, year + "-draft-complete");
}

function expectLotteryDisclosure(draw: Draft, result: Draft, lowestRevealed: number) {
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
    await officeResponse(office, "/lottery/reveal", () => button(office, new RegExp("^Reveal pick #" + number + " ")).click());
    const revealed = await publicRead<Draft>(delegate, "/draft", "/api/draft");
    expectLotteryDisclosure(draw, revealed, number);
    await expect(panel(delegate, "Lottery results").getByRole("listitem")).toHaveCount(17 - number);
    if (number === 16 || number === 1) {
      await expect(projector.getByText("Lottery reveal · No. " + number, exact)).toBeVisible();
      await shot(projector, year + "-lottery-reveal-" + number);
    }
  }
  await advance(office, year, "Draft");
}

export async function freeAgency(office: Page, delegate: Page, year: number) {
  await advance(office, year, "Free agency");
  await office.goto("/office/free-agency");
  const first = office.locator("section").filter({ has: button(office, "Record bid") }).first();
  const name = (await first.getByRole("heading").textContent())!.trim();
  const card = panel(office, name);
  const team = "SEA";
  const bid = async (cost: number, status?: number) => {
    await card.getByRole("combobox", { name: "Team", ...exact }).selectOption(team);
    await card.getByLabel("Bid salary").fill(String(cost));
    return officeResponse<Write<Bid>>(office, /^\/free-agents\/\d+\/bids$/, () => button(card, "Record bid").click(), { status });
  };
  expect((await bid(1)).data.attempt).toBe(1);
  expect((await bid(2)).data.attempt).toBe(2);
  await bid(3, 409);
  await expect(card.getByRole("alert")).toContainText("This team already used both bids for this player.");
  await expect(card.getByRole("table").getByRole("row")).toHaveCount(3);

  const { freeAgents } = await publicRead<{ freeAgents: FreeAgent[] }>(delegate, "/free-agents", "/api/free-agents");
  const listed = freeAgents.find(({ player }) => player.name === name);
  expect(listed).toMatchObject({ status: "AVAILABLE", salaryCost: null, signedTeam: null });
  expect(listed).not.toHaveProperty("bids");
  await expect(delegate.getByRole("heading", { name: /Free agents/i })).toBeVisible();
  await expect(delegate.getByRole("table", { name: /bid/i })).toHaveCount(0);
  await shot(office, year + "-free-agency-bids");

  const winner = card.getByRole("row").filter({ hasText: "Highest valid" });
  await button(winner, "Award").click();
  await officeResponse(office, /^\/free-agents\/\d+\/award$/, () => confirm(office, "Award bid"));
  await expect(card.getByText("Signed at 2 cost")).toBeVisible();
  const signed = await publicRead<{ freeAgents: FreeAgent[] }>(delegate, "/free-agents", "/api/free-agents");
  expect(signed.freeAgents.find(({ id }) => id === listed?.id)).toMatchObject({
    status: "SIGNED", signedTeam: team, salaryCost: 2,
  });
  await delegate.goto("/teams/" + team);
  await expect(panel(delegate, "Roster").getByRole("link", { name, ...exact })).toBeVisible();
  await shot(delegate, year + "-free-agency-signing");
}
