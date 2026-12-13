import assert from "node:assert/strict";
import { render, screen, waitFor, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { MemoryRouter } from "react-router";
import { describe, expect, it, vi } from "vitest";
import App from "../App";
import { api } from "../api/client";
import type { Draft, Game, PlayerDetail, Series } from "../api/types";
import regular from "../api/fixtures/regular.json";
import {
  fieldGoalRate,
  perGame,
  seasonAge,
  CapMeter,
  SalaryPips,
  StandingTable,
} from "./components";
import { DraftBoard } from "./draft-board";
import { Bracket, PublicBracket } from "./playoffs";

function open(path: string) {
  render(
    <MemoryRouter initialEntries={[path]}>
      <App />
    </MemoryRouter>,
  );
}

function phone() {
  const match = window.matchMedia.bind(window);
  vi.spyOn(window, "matchMedia").mockImplementation((query) =>
    Object.defineProperty(match(query), "matches", { value: false }),
  );
}

describe("delegate pages", () => {
  it("uses simulation dates and rounds integer stat ratios half up", () => {
    expect(seasonAge("2005-10-05", 2026, 1)).toBe(21);
    expect(seasonAge("2005-01-01", 2026, 73)).toBe(21);
    expect(seasonAge("2005-01-01", 2026, 74)).toBe(22);
    const [row] = regular.playerProfiles["jayson-tatum"].historicalStats;
    if (!row) throw new Error("Expected a historical season in the recording.");
    expect(perGame({ ...row, points: 1449, games: 60 }, "points")).toBe("24.2");
    expect(
      fieldGoalRate({ ...row, fieldGoalsMade: 585, fieldGoalsAttempted: 1200 }),
    ).toBe(".488");
  });

  it("shows the rookie status of a selected prospect in the directory", async () => {
    open("/players?q=dybantsa");
    const card = await screen.findByRole("link", { name: "AJ Dybantsa" });
    expect(within(card).getByText("Rookie")).toBeTruthy();
  });

  it("scales cap overflow and marks the actual limit", () => {
    const cap = {
      ...regular.teamProfiles.BOS.cap,
      used: 60,
      limit: 45,
      room: -15,
    };
    const { container } = render(<CapMeter cap={cap} abbr="DET" />);
    const overflow = container.querySelector<HTMLElement>(".cap-over");
    expect(overflow?.style.getPropertyValue("--cap-fill")).toBe("75%");
    expect(screen.getByText(/15 over/)).toBeTruthy();
  });

  it("emphasizes tied wins independently of conference seed", () => {
    const [division] = regular.standings.divisions;
    if (!division) throw new Error("Expected a recorded division.");
    const rows = division.teams
      .slice(0, 3)
      .map((row, i) => ({ ...row, seed: i + 2, wins: i ? 4 : 3, losses: i }));
    const { container } = render(
      <MemoryRouter>
        <StandingTable caption="Division" names={{}} rows={rows} />
      </MemoryRouter>,
    );
    expect(
      Array.from(
        container.querySelectorAll(".font-semibold"),
        (e) => e.textContent,
      ),
    ).toEqual(["4", "4"]);
  });

  it("switches the conference and wraps keyboard focus through the mobile tabs", async () => {
    phone();
    open("/standings");
    const user = userEvent.setup();
    const east = await screen.findByRole("tab", { name: "Eastern" });
    const west = screen.getByRole("tab", { name: "Western" });
    expect(east.getAttribute("aria-selected")).toBe("true");
    expect(east.tabIndex).toBe(0);
    expect(west.getAttribute("aria-selected")).toBe("false");
    expect(west.tabIndex).toBe(-1);
    for (const tab of [east, west]) {
      const controls = tab.getAttribute("aria-controls");
      assert(controls, "The tab should name the panel it controls.");
      expect(
        document.getElementById(controls)?.getAttribute("aria-labelledby"),
      ).toBe(tab.id);
    }
    east.focus();
    await user.keyboard("{ArrowLeft}");
    expect(west.getAttribute("aria-selected")).toBe("true");
    expect(west.tabIndex).toBe(0);
    expect(east.tabIndex).toBe(-1);
    expect(document.activeElement).toBe(west);
    expect(screen.getAllByRole("tabpanel")).toHaveLength(1);
    expect(
      within(screen.getByRole("tabpanel", { name: "Western" })).getByRole(
        "table",
      ),
    ).toBeTruthy();
    await user.keyboard("{ArrowRight}");
    expect(document.activeElement).toBe(east);
    expect(east.getAttribute("aria-selected")).toBe("true");
  });

  it("puts cap room ahead of the roster and opens the named player profile", async () => {
    open("/teams/BOS");
    const user = userEvent.setup();
    const cap = await screen.findByRole("heading", { name: "Salary cap" });
    const roster = screen.getByRole("heading", { name: "Roster" });
    expect(
      cap.compareDocumentPosition(roster) & Node.DOCUMENT_POSITION_FOLLOWING,
    ).toBeTruthy();
    await user.click(screen.getByRole("link", { name: "Jayson Tatum" }));
    expect(
      await screen.findByRole("heading", { name: "Jayson Tatum" }),
    ).toBeTruthy();
    expect(
      screen.getByRole("heading", { name: "Season history" }),
    ).toBeTruthy();
    await waitFor(() => {
      expect(document.title).toBe("Jayson Tatum · The League");
    });
  });

  it("shows one matchup and announces its winner after the series is revealed", () => {
    const series: Series = {
      id: 1,
      slot: "E-1-8",
      round: "FIRST_ROUND",
      conference: "EAST",
      higherSeedTeam: "BOS",
      lowerSeedTeam: "TOR",
      higherSeed: 1,
      lowerSeed: 8,
      higherSeedWins: 1,
      lowerSeedWins: 0,
      winnerTeam: "BOS",
      revealed: false,
      games: [],
    };
    const view = render(<Bracket projector series={[series]} />);
    const card = screen.getByRole("article", { name: "BOS versus TOR" });
    function row(team: string) {
      const element = within(card)
        .getByText(team, { exact: true })
        .closest<HTMLElement>(".series-team");
      assert(element, "Expected a bracket entry for " + team);
      return within(element);
    }
    expect(row("BOS").getByText("1", { selector: "strong" })).toBeTruthy();
    expect(row("TOR").getByText("0", { selector: "strong" })).toBeTruthy();
    expect(
      within(card).queryByRole("img", { name: "Series winner" }),
    ).toBeNull();
    view.rerender(
      <Bracket
        projector
        series={[
          { ...series, higherSeedWins: 4, lowerSeedWins: 2, revealed: true },
        ]}
      />,
    );
    expect(row("BOS").getByText("4", { selector: "strong" })).toBeTruthy();
    expect(row("TOR").getByText("2", { selector: "strong" })).toBeTruthy();
    expect(row("BOS").getByRole("img", { name: "Series winner" })).toBeTruthy();
    expect(row("TOR").queryByRole("img", { name: "Series winner" })).toBeNull();
    const final = { ...series, higherSeedWins: 4, lowerSeedWins: 2 };
    const bracket = (revealed: boolean) => (
      <MemoryRouter>
        <PublicBracket series={[{ ...final, revealed }]} />
      </MemoryRouter>
    );
    view.rerender(bracket(false));
    expect(screen.queryByRole("img", { name: "Series winner" })).toBeNull();
    expect(screen.getByRole("status").textContent).toBe("");
    view.rerender(bracket(true));
    expect(screen.getByRole("status").textContent).toBe(
      "BOS won the series 4–2.",
    );
    view.rerender(bracket(true));
    expect(screen.getByRole("status").textContent).toBe(
      "BOS won the series 4–2.",
    );
  });

  it("shows an accessible numeric salary and bounds decoration for large contracts", () => {
    const { container } = render(<SalaryPips cost={401} />);
    expect(container.textContent).toBe("Salary cost 401");
    expect(container.querySelectorAll(".salary-pips i")).toHaveLength(4);
  });

  it("replaces a day by keyboard, requests the selected season and preserves filters", async () => {
    const early = {
      ...regular.gameDetails["49"].game,
      seasonYear: 2027,
      stage: "PLAYOFFS",
      homeTeam: "BOS",
    } as Game;
    const late = {
      ...regular.gameDetails["50"].game,
      seasonYear: 2027,
      stage: "PLAYOFFS",
      homeTeam: "BOS",
    } as Game;
    const schedule = vi.spyOn(api, "schedule").mockImplementation((filters) =>
      Promise.resolve({
        day: Number(filters?.day),
        seasonYear: 2027,
        nextOffset: null,
        games:
          filters?.day === 41
            ? [{ ...late, day: 41 }]
            : [{ ...early, day: 40 }],
      }),
    );
    open("/schedule?fromDay=40&toDay=41&team=BOS&stage=PLAYOFFS&season=2027");
    const user = userEvent.setup();
    expect(
      await screen.findByText("2027–28 · Simulation results · Days 40–41"),
    ).toBeTruthy();
    const day = await screen.findByRole<HTMLInputElement>("spinbutton", {
      name: "Day",
    });
    expect(day.valueAsNumber).toBe(40);
    expect(
      screen.getByRole<HTMLButtonElement>("button", { name: "Previous day" })
        .disabled,
    ).toBe(true);
    const first = await screen.findByRole<HTMLAnchorElement>("link", {
      name: /Final/,
    });
    expect(first.getAttribute("href")).toBe("/games/49");
    expect(schedule).toHaveBeenCalledWith(
      { day: 40, season: 2027, stage: "PLAYOFFS", team: "BOS" },
      expect.any(AbortSignal),
    );
    await user.clear(day);
    await user.type(day, "41{Enter}");
    const second = await screen.findByRole<HTMLAnchorElement>("link", {
      name: /Final/,
    });
    expect(second.getAttribute("href")).toBe("/games/50");
    expect(first.isConnected).toBe(false);
    expect(schedule).toHaveBeenLastCalledWith(
      { day: 41, season: 2027, stage: "PLAYOFFS", team: "BOS" },
      expect.any(AbortSignal),
    );
    expect(
      screen.getByRole<HTMLInputElement>("spinbutton", { name: "Day" })
        .valueAsNumber,
    ).toBe(41);
    expect(
      screen.getByRole<HTMLButtonElement>("button", { name: "Next day" })
        .disabled,
    ).toBe(true);
    const allDays = screen.getByRole<HTMLAnchorElement>("link", {
      name: "All days",
    });
    expect(Object.fromEntries(new URL(allDays.href).searchParams)).toEqual({
      day: "41",
      season: "2027",
      stage: "PLAYOFFS",
      team: "BOS",
    });
  });

  it("disables next day at the public API limit", async () => {
    open("/schedule?day=10000");
    expect(
      (await screen.findByRole<HTMLInputElement>("spinbutton", { name: "Day" }))
        .max,
    ).toBe("10000");
    expect(
      screen.getByRole<HTMLButtonElement>("button", { name: "Next day" })
        .disabled,
    ).toBe(true);
  });

  it("commits a trimmed search, clears its offset, and rejects an oversized UTF-8 term", async () => {
    const player = regular.playerProfiles["jayson-tatum"].player;
    const players = vi.spyOn(api, "players").mockImplementation((query) =>
      Promise.resolve({
        players:
          query?.q === "Jayson"
            ? [
                {
                  ...player,
                  openingSalaryCost: player.salaryCost,
                  activeSalaryCost: player.salaryCost,
                },
              ]
            : [],
        nextOffset: null,
      }),
    );
    open("/players?offset=9999");
    const user = userEvent.setup();
    expect(
      await screen.findByRole("button", { name: "First page" }),
    ).toBeTruthy();
    expect(screen.queryByText("10000–9999")).toBeNull();
    const field = within(screen.getByRole("main")).getByRole("searchbox", {
      name: "Search",
    });
    await user.type(field, " Jayson ");
    expect(
      await screen.findByRole("link", { name: "Jayson Tatum" }),
    ).toBeTruthy();
    expect(players).toHaveBeenLastCalledWith(
      expect.objectContaining({ q: "Jayson", offset: 0 }),
      expect.any(AbortSignal),
    );
    await user.clear(field);
    await user.paste("é".repeat(40));
    await waitFor(() => {
      expect(players).toHaveBeenLastCalledWith(
        expect.objectContaining({ q: "é".repeat(40) }),
        expect.any(AbortSignal),
      );
    });
    const calls = players.mock.calls.length;
    await user.paste("é");
    expect((await screen.findByRole("alert")).textContent).toBe(
      "Enter a search of at most 80 bytes.",
    );
    expect(screen.getByRole("searchbox", { name: "Search" })).toBe(field);
    expect(screen.queryByText("Player results")).toBeNull();
    await new Promise((resolve) => setTimeout(resolve, 300));
    expect(players).toHaveBeenCalledTimes(calls);
    expect(players).not.toHaveBeenCalledWith(
      expect.objectContaining({ q: "é".repeat(41) }),
      expect.any(AbortSignal),
    );
  });

  it("attributes the newest played simulation season to a league total after a trade", async () => {
    const profile = regular.playerProfiles["jayson-tatum"] as PlayerDetail;
    const stats = profile.currentSeasonStats ?? profile.historicalStats[0];
    if (!stats)
      throw new Error("The player fixture needs at least one season of stats.");
    vi.spyOn(api, "player").mockResolvedValue({
      ...profile,
      player: { ...profile.player, team: "TOR" },
      currentSeasonStats: null,
      seasonStats: [
        { ...stats, seasonYear: 2026, games: 16 },
        { ...stats, seasonYear: 2027, games: 5 },
      ],
    });
    open("/players/traded-player");
    expect(await screen.findByText("2027–28 · Simulation")).toBeTruthy();
    const table = screen.getByRole("table", { name: "Season statistics" });
    expect(within(table).getAllByText("League total")).toHaveLength(2);
    expect(within(table).queryByText("TOR")).toBeNull();
  });
});

it("shows only one retry for a failed popularity page", async () => {
  vi.spyOn(api, "popularity").mockRejectedValue(
    new Error("History unavailable"),
  );
  open("/popularity");
  expect(await screen.findByRole("alert")).toBeTruthy();
  expect(screen.getAllByRole("button", { name: "Retry" })).toHaveLength(1);
});

it("labels an exhausted open bidding window", async () => {
  vi.spyOn(api, "status").mockResolvedValue({
    ...regular.status,
    phase: "FREE_AGENCY",
  });
  vi.spyOn(api, "freeAgents").mockResolvedValue({
    seasonYear: 2027,
    maxIndividualSalary: 4,
    freeAgents: [],
  });
  open("/free-agents");
  expect(await screen.findByText("Bids are open.")).toBeTruthy();
  expect(await screen.findByText(/No available players remain/)).toBeTruthy();
});

it("counts protection slots by origin and distinguishes passes from forfeitures", () => {
  const draft = structuredClone(regular.draft) as Draft;
  const round = draft.picks
    .filter((pick) => pick.round === 2)
    .sort((a, b) => (a.pickNumber ?? Infinity) - (b.pickNumber ?? Infinity));
  const [first, second, third] = round;
  if (!first || !second || !third)
    throw new Error("Expected three picks in the second round.");
  const origins = [
    "SEA",
    "LVJ",
    "DEN",
    ...round
      .map((pick) => pick.originalTeam)
      .filter((team) => !["SEA", "LVJ", "DEN"].includes(team)),
  ];
  round.forEach((pick, i) =>
    Object.assign(pick, {
      year: 2027,
      originalTeam: origins[i],
      playerSlug: null,
      status: "AVAILABLE",
    }),
  );
  Object.assign(first, { status: "FORFEITED", ownerTeam: "DEN" });
  Object.assign(second, { status: "FORFEITED", ownerTeam: null });
  Object.assign(third, { status: "UNRESOLVED", ownerTeam: "BOS" });
  render(
    <MemoryRouter>
      <DraftBoard draft={draft} />
    </MemoryRouter>,
  );
  expect(screen.getByText("Passed")).toBeTruthy();
  expect(screen.getByText("Forfeited")).toBeTruthy();
  expect(
    screen.getByText("Via DEN · Legacy #31 · Provisional owner"),
  ).toBeTruthy();
});
