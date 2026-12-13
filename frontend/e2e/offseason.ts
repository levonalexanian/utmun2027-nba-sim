import assert from "node:assert/strict";
import { projectorPoll, publicPoll } from "../src/ui/polling";
import { readFileSync } from "node:fs";
import { expect, test, type Page } from "@playwright/test";
import type {
  ApiProblem,
  Bid,
  OfficeFreeAgent,
  Draft,
  Expansion,
  FreeAgent,
  Pick,
  Write,
} from "../src/api/types";
import {
  advance,
  button,
  confirm,
  exact,
  officeGet,
  officeResponse,
  officeToken,
  panel,
  phase,
  publicRead,
  shot,
} from "./office";

export const openingRosters = new Map<string, string[]>();
for (const row of readFileSync(
  new URL("../../prisma/seed/opening-rosters.tsv", import.meta.url),
  "utf8",
)
  .trim()
  .split("\n")
  .slice(1)) {
  const [team, slug] = row.split("\t");
  assert(team && slug, "Malformed opening-roster row: " + row);
  const roster = openingRosters.get(team) ?? [];
  roster.push(slug);
  openingRosters.set(team, roster);
}

export async function expansion(office: Page, delegate: Page) {
  await office.goto("/office/expansion");
  const teams = office.getByLabel("Existing team");
  await expect(teams.locator("option")).toHaveCount(31);
  const abbreviations = (
    await teams
      .locator("option")
      .evaluateAll((options: HTMLOptionElement[]) =>
        options.map(({ value }) => value),
      )
  ).filter(Boolean);
  await expect(button(office, "Toss coin")).toBeDisabled();

  const protectedPlayers = new Set<string>();
  const expectedProtections = abbreviations.map((team) => {
    const roster = openingRosters.get(team);
    assert(roster, "Missing opening roster for " + team);
    return { team, playerSlugs: roster.slice(0, 8) };
  });
  for (const { team, playerSlugs } of expectedProtections) {
    await teams.selectOption(team);
    const choices = panel(office, "Protections").getByRole("checkbox");
    await expect(choices).toHaveCount(15);
    for (let index = 0; index < 8; index++) await choices.nth(index).check();
    await expect(choices.nth(8)).toBeDisabled();
    const { data } = await officeResponse<Write<Expansion>>(
      office,
      "/expansion/protections/" + team,
      () => button(office, "Save protected eight").click(),
      { method: "PUT" },
    );
    const protection = data.protections.find((entry) => entry.team === team);
    assert(protection, "Missing saved protections for " + team);
    expect([...protection.playerSlugs].sort()).toEqual([...playerSlugs].sort());
    protection.playerSlugs.forEach((slug) => protectedPlayers.add(slug));
  }
  await expect(teams.getByRole("option", { name: /8\/8/ })).toHaveCount(30);
  await button(office, "Lock protections").click();
  const locked = await officeResponse<Write<Expansion>>(
    office,
    "/expansion/lock",
    () => confirm(office, "Lock protections"),
  );
  const sorted = (items: Expansion["protections"]) =>
    items
      .map(({ team, playerSlugs }) => [team, [...playerSlugs].sort()])
      .sort();
  expect(sorted(locked.data.protections)).toEqual(sorted(expectedProtections));
  expect(protectedPlayers.size).toBe(240);
  expect(locked.data.available).toHaveLength(210);
  expect(
    locked.data.available.filter(({ slug }) => protectedPlayers.has(slug)),
  ).toEqual([]);
  await expect(
    panel(office, "Protections").getByRole("checkbox", { checked: true }),
  ).toHaveCount(8);
  await expect(
    panel(office, "Protections")
      .getByRole("checkbox", { checked: true })
      .first(),
  ).toBeDisabled();

  await button(office, "Toss coin").click();
  const { data: draw } = await officeResponse<Write<Expansion>>(
    office,
    "/expansion/coin-toss",
    () => confirm(office, "Toss coin"),
  );
  const { firstTeam } = draw;
  assert(
    firstTeam === "SEA" || firstTeam === "LVJ",
    "An expansion team should win the coin toss.",
  );
  const secondTeam = firstTeam === "SEA" ? "LVJ" : "SEA";
  const search = office.getByRole("searchbox", {
    name: "Search available players",
  });
  for (const name of ["Cam Christie", "Cameron Christie"]) {
    await search.fill(name);
    await expect(
      panel(office, "Available pool").getByRole("button", {
        name: /LAC Cam Christie/,
      }),
    ).toBeEnabled();
  }
  let board = draw;
  for (const [index, source] of abbreviations
    .slice()
    .sort()
    .slice(0, 24)
    .entries()) {
    await test.step(`2026 expansion selection ${String(index + 1)} from ${source}`, async () => {
      const destination = index % 2 === 0 ? firstTeam : secondTeam;
      await expect(
        office.getByText(destination + " on the clock", exact),
      ).toBeVisible();
      const slug = openingRosters.get(source)?.[8];
      assert(
        slug,
        "Expected a ninth player on the opening roster for " + source,
      );
      const available = board.available.find((player) => player.slug === slug);
      assert(
        available,
        "Expected the ninth player from " + source + " to be eligible.",
      );
      const eligible = board.available.filter(
        (player) => player.team === source,
      );
      expect(available.team).toBe(source);
      await search.fill(available.name);
      const selection = button(
        panel(office, "Available pool"),
        `${source} ${available.name} ${String(available.salaryCost)} cost`,
      );
      async function choose() {
        await selection.click();
        const { data } = await officeResponse<Write<Expansion>>(
          office,
          "/expansion/picks",
          () => confirm(office, "Confirm pick"),
          { status: 201 },
        );
        expect(data.picks.at(-1)).toMatchObject({
          pickNumber: index + 1,
          fromTeam: source,
          toTeam: destination,
          playerSlug: slug,
        });
        const lost = new Set(data.picks.map(({ fromTeam }) => fromTeam));
        expect(
          data.available.filter(
            ({ team, slug }) =>
              (team !== null && lost.has(team)) || protectedPlayers.has(slug),
          ),
        ).toEqual([]);
        return data;
      }
      board = await choose();
      expect(protectedPlayers.has(slug)).toBe(false);
      await expect(selection).toHaveCount(0);
      if (index === 0) {
        const teammate = eligible.find((player) => player.slug !== slug);
        assert(teammate, "Expected a second eligible player.");
        await search.fill(teammate.name);
        const other = button(
          panel(office, "Available pool"),
          `${source} ${teammate.name} ${String(teammate.salaryCost)} cost`,
        );
        await expect(other).toHaveCount(0);
        await button(office, "Undo last pick").click();
        const { data: undone } = await officeResponse<Write<Expansion>>(
          office,
          "/expansion/picks/undo",
          () => confirm(office, "Undo pick"),
        );
        expect(undone.onTheClock).toBe(destination);
        expect(
          undone.available.filter((player) => player.team === source),
        ).toEqual(eligible);
        await expect(other).toBeVisible();
        await search.fill(available.name);
        await expect(selection).toBeVisible();
        await delegate.goto("/teams/" + source);
        await expect(
          panel(delegate, "Roster").getByRole("link", {
            name: available.name,
            ...exact,
          }),
        ).toBeVisible();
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
      await expect(
        panel(delegate, "Roster").getByRole("link", {
          name: pick.playerName,
          ...exact,
        }),
      ).toBeVisible();
    }
  }
  await shot(delegate, "02-expansion-delegate-roster");
}

export async function saveOpeningOrder(office: Page) {
  for (const [label, number] of Object.entries({
    "SEA · Round 1": 16,
    "LVJ · Round 1": 24,
    "SEA · Round 2": 48,
    "LVJ · Round 2": 56,
  })) {
    await office.getByLabel(label).fill(String(number));
  }
  await button(office, "Save pick order").click();
  const result = await officeResponse<Write<Draft>>(
    office,
    "/draft/order",
    () => confirm(office, "Save pick order"),
    { method: "PUT" },
  );
  const board = result.data;
  expect(board.picks).toEqual(
    expect.arrayContaining([
      expect.objectContaining({ originalTeam: "SEA", pickNumber: 16 }),
      expect.objectContaining({ originalTeam: "LVJ", pickNumber: 24 }),
      expect.objectContaining({ originalTeam: "SEA", pickNumber: 48 }),
      expect.objectContaining({ originalTeam: "LVJ", pickNumber: 56 }),
    ]),
  );
  const published = readFileSync(
    new URL(
      "../../prisma/seed/draft-picks/published-2026.tsv",
      import.meta.url,
    ),
    "utf8",
  )
    .trim()
    .split("\n")
    .slice(1)
    .map((line) => line.split("\t"));
  for (const round of [1, 2]) {
    const legacy = board.picks
      .filter(
        (pick) =>
          pick.round === round && !["SEA", "LVJ"].includes(pick.originalTeam),
      )
      .sort((a, b) => (a.pickNumber ?? Infinity) - (b.pickNumber ?? Infinity));
    expect(
      legacy.map((pick) => [pick.originalPickNumber, pick.originalTeam]),
    ).toEqual(
      published
        .filter(([, r]) => Number(r) === round)
        .map(([number, , team]) => [Number(number), team]),
    );
  }
  return board;
}

export async function draft(
  office: Page,
  delegate: Page,
  projector: Page,
  year: number,
) {
  let board = await officeResponse<Draft>(
    office,
    "/draft",
    () => office.goto("/office/draft"),
    { method: "GET" },
  );
  if (year === 2026) board = await saveOpeningOrder(office);
  await projector.goto("/screen/draft");
  await expect(projector.getByText("Pick 1 · Round 1", exact)).toBeVisible();
  const picker = panel(office, "Prospect selection");
  const names = new Set<string>();
  for (let number = 1; number <= 64; number++) {
    await test.step(`${String(year)} rookie selection ${String(number)}`, async () => {
      const clock = picker.getByText(
        new RegExp("on the clock · Pick " + String(number) + "$"),
      );
      await expect(clock).toBeVisible();
      const pick = board.picks.find(({ pickNumber }) => pickNumber === number);
      assert(pick, "Missing pick " + String(number));
      if (pick.status === "UNRESOLVED") {
        await button(
          office,
          new RegExp("^Edit pick " + String(number) + ","),
        ).click();
        const editor = panel(office, "Resolve pick " + String(number));
        const owner = editor.getByRole("combobox", { name: "Owner", ...exact });
        if (!pick.ownerTeam) await owner.selectOption(pick.originalTeam);
        await editor
          .getByLabel("Reason")
          .fill("Dais ruling for the conference exercise");
        await button(editor, "Resolve pick").click();
        await officeResponse<Write<Pick>>(
          office,
          `/draft/picks/${String(pick.id)}`,
          () => confirm(office, "Resolve pick"),
          { method: "PATCH" },
        );
      }
      const keyboardPick = year === 2026 && number === 1;
      const prospect = board.prospects[number === 2 ? 1 : 0];
      assert(prospect, "Expected a prospect to select.");
      const { scoutingRank, player } = prospect;
      const choice = button(
        picker,
        `#${String(scoutingRank)} ${player.name} ${player.position}`,
      );
      await choice.click();
      if (number === 1) await picker.getByLabel("Morale boost").check();
      if (keyboardPick) await choice.press("Enter");
      else await button(picker, /^Select /).click();
      board = (
        await officeResponse<Write<Draft>>(
          office,
          `/draft/picks/${String(pick.id)}/select`,
          () => confirm(office, "Confirm pick"),
        )
      ).data;
      const selected = board.picks.find(
        ({ pickNumber }) => pickNumber === number,
      );
      assert(
        selected?.playerSlug,
        "Expected a player to be selected at pick " + String(number),
      );
      expect(selected.status).toBe("USED");
      expect(selected.moraleBoost).toBe(number === 1);
      expect(selected.playerSlug).toBe(player.slug);
      expect(names.has(selected.playerSlug)).toBe(false);
      names.add(selected.playerSlug);
      if (number === 1) {
        await expect(
          projector.getByText("Pick 2 · Round 1", exact),
        ).toBeVisible();
        assert(
          selected.playerName,
          "The first pick should include the player's name.",
        );
        await expect(
          projector.getByText(selected.playerName, exact),
        ).toBeVisible();
        await shot(projector, String(year) + "-draft-on-the-clock");
        if (keyboardPick) {
          expect(selected.playerSlug).toBe("aj-dybantsa");
          await delegate.goto("/draft");
          await expect(
            panel(delegate, "Round 1").getByRole("link", {
              name: "AJ Dybantsa",
              ...exact,
            }),
          ).toBeVisible();
          assert(selected.ownerTeam, "The first pick should have an owner.");
          await delegate.goto("/teams/" + selected.ownerTeam);
          await expect(
            panel(delegate, "Roster").getByRole("link", {
              name: "AJ Dybantsa",
              ...exact,
            }),
          ).toBeVisible();
        }
      }
    });
  }
  expect(board.onTheClock).toBeNull();
  expect(board.picks.filter(({ status }) => status === "USED")).toHaveLength(
    64,
  );
  expect(board.prospects.some(({ player }) => names.has(player.slug))).toBe(
    false,
  );
  expect(names.size).toBe(64);
  await expect(
    projector.getByRole("heading", { name: "Draft complete" }),
  ).toBeVisible();
  await delegate.goto("/draft");
  for (const round of [1, 2]) {
    await expect(
      panel(delegate, "Round " + String(round)).getByRole("link"),
    ).toHaveCount(32);
  }
  await shot(projector, String(year) + "-draft-complete");
}

function expectLotteryDisclosure(
  draw: Draft,
  result: Draft,
  lowestRevealed: number,
) {
  expect(result.onTheClock).toBeNull();
  expect(result.lottery.revealedCount).toBe(17 - lowestRevealed);
  expect(result.lottery.slots).toEqual(
    draw.lottery.slots.filter(({ pickNumber }) => pickNumber >= lowestRevealed),
  );
  const publishedPositions = new Map(
    result.picks.map(({ id, pickNumber }) => [id, pickNumber]),
  );
  for (const pick of draw.picks) {
    const position = pick.pickNumber;
    assert(position !== null, "The lottery draw should assign a pick number.");
    expect(publishedPositions.get(pick.id)).toBe(
      position < lowestRevealed ? null : position,
    );
  }
}

export async function lottery(
  office: Page,
  delegate: Page,
  projector: Page,
  year: number,
) {
  await advance(office, year, "Draft lottery");
  await office.goto("/office/draft");
  await expect(
    office.getByRole("table", { name: "Lottery odds" }).locator("tbody tr"),
  ).toHaveCount(16);
  await button(office, "Run lottery").click();
  const { data: draw } = await officeResponse<Write<Draft>>(
    office,
    "/lottery/run",
    () => confirm(office, "Run lottery"),
  );
  expect(draw.lottery.slots).toHaveLength(16);

  for (const slot of draw.lottery.slots) {
    const picks = draw.picks.filter(
      (pick) => pick.round === 1 && pick.pickNumber === slot.pickNumber,
    );
    expect(picks).toHaveLength(1);
    expect(picks[0]?.originalTeam).toBe(slot.team);
  }
  expectLotteryDisclosure(
    draw,
    await publicRead<Draft>(delegate, "/draft", "/api/draft"),
    17,
  );
  await expect(
    delegate.getByText("Lottery results are awaiting the first reveal."),
  ).toBeVisible();
  await projector.goto("/screen/draft");
  await expect(
    projector.getByRole("heading", { name: "Awaiting reveal" }),
  ).toBeVisible();
  await shot(projector, String(year) + "-lottery-hidden");

  const clock = projector.locator(".screen-clock");
  await clock.evaluate((element) => {
    const seen: string[] = [];
    new MutationObserver(() => {
      const label = element.querySelector(".screen-reveal p")?.textContent;
      const team = element.querySelector(".team-chip")?.textContent;
      if (!label || !team) return;
      const pair = label + " " + team;
      if (seen.at(-1) !== pair) {
        seen.push(pair);
        element.dataset.reveals = seen.join(",");
      }
    }).observe(element, {
      childList: true,
      subtree: true,
      characterData: true,
    });
  });
  const order = [...draw.lottery.slots].sort(
    (a, b) => b.pickNumber - a.pickNumber,
  );
  for (let number = 16; number >= 1; number--) {
    await test.step(`${String(year)} lottery reveals No. ${String(number)}`, async () => {
      const trigger = button(
        office,
        new RegExp("^Reveal pick #" + String(number) + " "),
      );
      await expect(trigger).toBeEnabled();
      await officeResponse(office, "/lottery/reveal", async () => {
        if (number === 16) {
          await office.locator("body").evaluate((body) => {
            const focused = body.ownerDocument.activeElement;
            if (focused instanceof HTMLElement) focused.blur();
          });
          await office.keyboard.press("Space");
        } else await trigger.click();
      });
      const revealed = await publicRead<Draft>(
        delegate,
        "/draft",
        "/api/draft",
      );
      expectLotteryDisclosure(draw, revealed, number);
      const slots = order.slice(0, 17 - number);
      await delegate.bringToFront();
      await delegate.clock.fastForward(publicPoll + 500);
      await expect(
        panel(delegate, "Lottery results").getByRole("listitem"),
      ).toHaveText(
        slots.map(({ pickNumber, team }) => "#" + String(pickNumber) + team),
      );
      await projector.bringToFront();
      await projector.clock.fastForward(projectorPoll + 500);
      await expect(clock).toHaveAttribute(
        "data-reveals",
        slots
          .map(
            ({ pickNumber, team }) =>
              "Lottery reveal · No. " + String(pickNumber) + " " + team,
          )
          .join(","),
      );
      if (number === 16 || number % 3 === 1 || number === 8) {
        await projector.bringToFront();
        const label = projector.getByText(
          "Lottery reveal · No. " + String(number),
          exact,
        );
        await expect(label).toBeVisible();
        const slot = draw.lottery.slots.find(
          ({ pickNumber }) => pickNumber === number,
        );
        assert(slot, "Missing lottery slot " + String(number));
        await expect(
          label.locator("..").getByText(slot.team, exact),
        ).toBeVisible();
        if (number > 1)
          expect(
            revealed.lottery.slots.some(
              ({ pickNumber }) => pickNumber === number - 1,
            ),
          ).toBe(false);
        await shot(
          projector,
          String(year) + "-lottery-reveal-" + String(number),
        );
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
  const { freeAgents } = await publicRead<{ freeAgents: FreeAgent[] }>(
    delegate,
    "/free-agents",
    "/api/free-agents",
  );
  const listed = freeAgents.find(({ player }) => player.name === name);
  assert(listed, "Expected a free-agent listing for " + name);
  expect(listed.allowedTeams).toEqual([]);
  const route = `/free-agents/${String(listed.id)}`;
  const prepareBid = async (team: string, cost: number, notes = "") => {
    await card
      .getByRole("combobox", { name: "Team", ...exact })
      .selectOption(team);
    await card.getByLabel("Bid salary").fill(String(cost));
    await card.getByLabel("Bid note").fill(notes);
  };
  const postBid = () => button(card, "Record bid").click();
  await expect(
    panel(delegate, "Available pool").getByRole("link", { name, ...exact }),
  ).toBeVisible();
  const offers = [
    ["SEA", 1, 1],
    ["LVJ", 1, 2],
    ["SEA", 2, 3],
  ] as const;
  for (const [bidder, attempt, salaryCost] of offers) {
    await prepareBid(bidder, salaryCost);
    const { data } = await officeResponse<Write<Bid>>(
      office,
      route + "/bids",
      postBid,
      { status: 201 },
    );
    expect(data).toMatchObject({
      team: bidder,
      attempt,
      salaryCost,
      valid: true,
    });
  }
  await prepareBid(team, 3, "Keep the rejected offer visible");
  await expect(button(card, "Record bid")).toBeDisabled();
  const third = await office.request.post("/api/admin" + route + "/bids", {
    headers: { Authorization: "Bearer " + officeToken() },
    data: {
      team,
      expectedBidRound: 1,
      salaryCost: 3,
      notes: "Keep the rejected offer visible",
    },
  });
  expect(third.status()).toBe(409);
  const { error } = (await third.json()) as { error: ApiProblem };
  expect(error).toMatchObject({
    code: "BID_LIMIT",
    message: "This team already used both bids for this player.",
  });
  await expect(card.getByRole("alert")).toContainText(error.message);
  await expect(card.getByLabel("Bid salary")).toHaveValue("3");
  await expect(card.getByLabel("Bid note")).toHaveValue(
    "Keep the rejected offer visible",
  );
  await expect(card.getByRole("table").locator("tbody tr")).toHaveText([
    /SEA.*1.*1/,
    /LVJ.*1.*2/,
    /SEA.*2.*3/,
  ]);
  const rows = card.getByRole("table").locator("tbody tr");
  await expect(rows).toHaveCount(3);
  expect(
    await rows.evaluateAll((items) =>
      items.map((row) =>
        Array.from(row.children)
          .slice(0, 3)
          .map((cell) => cell.textContent),
      ),
    ),
  ).toEqual(offers.map((offer) => offer.map(String)));

  const publicListings = await publicRead<{ freeAgents: FreeAgent[] }>(
    delegate,
    "/free-agents",
    "/api/free-agents",
  );
  const current = publicListings.freeAgents.find(({ id }) => id === listed.id);
  expect(current).toMatchObject({
    status: "AVAILABLE",
    salaryCost: null,
    signedTeam: null,
  });
  expect(current).not.toHaveProperty("bids");
  await expect(
    delegate.getByRole("heading", { name: /Free agents/i }),
  ).toBeVisible();
  await expect(delegate.getByRole("table", { name: /bid/i })).toHaveCount(0);
  await shot(office, String(year) + "-free-agency-bids");

  const winner = card.getByRole("row").filter({ hasText: "Highest valid" });
  await expect(winner.locator("th")).toHaveText(team);
  await expect(winner.locator("td").nth(1)).toHaveText("3");
  await button(winner, "Award").click();
  await officeResponse(office, route + "/award", () =>
    confirm(office, "Award bid"),
  );
  await expect(card.getByText("Signed at 3 cost")).toBeVisible();
  const signed = await publicRead<{ freeAgents: FreeAgent[] }>(
    delegate,
    "/free-agents",
    "/api/free-agents",
  );
  expect(signed.freeAgents.find(({ id }) => id === listed.id)).toMatchObject({
    status: "SIGNED",
    signedTeam: team,
    salaryCost: 3,
  });
  const after = await officeGet<{ freeAgents: OfficeFreeAgent[] }>(
    office,
    "/free-agents",
  );
  expect(
    after.freeAgents
      .find(({ id }) => id === listed.id)
      ?.bids.find(({ team }) => team === "LVJ")?.status,
  ).toBe("REJECTED");
  const row = panel(delegate, "Signed results")
    .getByRole("listitem")
    .filter({ hasText: name });
  await expect(row).toContainText("Salary cost 3", {
    timeout: publicPoll + 5000,
  });
  await expect(row.getByText(team, exact)).toBeVisible();
  await delegate.goto("/teams/" + team);
  await expect(
    panel(delegate, "Roster").getByRole("link", { name, ...exact }),
  ).toBeVisible();
  await shot(delegate, String(year) + "-free-agency-signing");
}
