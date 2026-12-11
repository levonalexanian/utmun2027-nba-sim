import { cleanup, render, screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { MemoryRouter } from "react-router";
import { afterEach, describe, expect, it } from "vitest";
import App from "../App";
import { Bracket } from "./playoffs";

afterEach(cleanup);

function open(path: string) {
  render(<MemoryRouter initialEntries={[path]}><App /></MemoryRouter>);
}

describe("delegate pages", () => {
  it("switches the conference and moves keyboard focus through the tabs", async () => {
    open("/standings");
    const user = userEvent.setup();
    const east = await screen.findByRole("tab", { name: "Eastern" });
    expect(east.getAttribute("aria-selected")).toBe("true");
    east.focus();
    await user.keyboard("{ArrowRight}");
    const west = screen.getByRole("tab", { name: "Western" });
    expect(west.getAttribute("aria-selected")).toBe("true");
    expect(document.activeElement).toBe(west);
    expect(within(screen.getByRole("tabpanel", { name: "Western" })).getByRole("table")).toBeTruthy();
  });

  it("puts cap room ahead of the roster and opens the named player profile", async () => {
    open("/teams/BOS");
    const user = userEvent.setup();
    const cap = await screen.findByRole("heading", { name: "Salary cap" });
    const roster = screen.getByRole("heading", { name: "Roster" });
    expect(cap.compareDocumentPosition(roster) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    await user.click(screen.getByRole("link", { name: "Jayson Tatum" }));
    expect(await screen.findByRole("heading", { name: "Jayson Tatum" })).toBeTruthy();
    expect(screen.getByRole("heading", { name: "Season history" })).toBeTruthy();
  });

  it("shows a public playoff matchup while the series is in progress", () => {
    render(<Bracket series={[{
      id: 1, slot: "E1", round: "FIRST_ROUND", conference: "EAST",
      higherSeedTeam: "BOS", lowerSeedTeam: "TOR", higherSeed: 1, lowerSeed: 8,
      higherSeedWins: 1, lowerSeedWins: 0, winnerTeam: null, revealed: false, games: [],
    }]} />);
    const [series] = screen.getAllByRole("article", { name: "BOS versus TOR" });
    expect(within(series!).getByText("BOS")).toBeTruthy();
    expect(within(series!).getByText("TOR")).toBeTruthy();
    expect(within(series!).queryByLabelText("Series winner")).toBeNull();
  });

  it("steps through the day range from a simulation", async () => {
    open("/schedule?fromDay=40&toDay=41");
    const user = userEvent.setup();
    expect(screen.getByText("Simulation results · Days 40–41")).toBeTruthy();
    const day = screen.getByRole("spinbutton", { name: "Day" }) as HTMLInputElement;
    expect(day.valueAsNumber).toBe(40);
    expect((screen.getByRole("button", { name: "Previous day" }) as HTMLButtonElement).disabled).toBe(true);
    await user.click(screen.getByRole("button", { name: "Next day" }));
    expect(day.valueAsNumber).toBe(41);
    expect((screen.getByRole("button", { name: "Next day" }) as HTMLButtonElement).disabled).toBe(true);
    expect(screen.getByRole("link", { name: "All days" }).getAttribute("href")).toBe("/schedule?day=41");
  });
});
