import { render, screen, within } from "@testing-library/react";
import { MemoryRouter } from "react-router";
import { expect, it, vi } from "vitest";
import App from "../App";
import type { FixturePhase } from "../api/mock";
import type { Transport } from "../api/transport";
import type { Schedule } from "../api/types";

const scenario = vi.hoisted((): { phase: FixturePhase; hide: boolean } => ({
  phase: "regular",
  hide: false,
}));

vi.mock("../api/client", async () => {
  const { createClient } = await import("../api/create-client");
  const { createFixtureTransport } = await import("../api/mock");
  const transport: Transport = async <T,>(
    path: string,
    options?: Parameters<Transport>[1],
  ) => {
    const request = createFixtureTransport(scenario.phase);
    if (scenario.hide && path === "/schedule") {
      const schedule = await request<Schedule>(path, options);
      return {
        ...schedule,
        games: schedule.games.map((game) => ({
          ...game,
          revealed: false,
          status: "SCHEDULED",
          homeScore: null,
          awayScore: null,
        })),
      } as T;
    }
    return request<T>(path, options);
  };
  return { api: createClient(transport), fixtureMode: true };
});

function open(route: string, phase: typeof scenario.phase, hide = false) {
  scenario.phase = phase;
  scenario.hide = hide;
  render(
    <MemoryRouter initialEntries={[route]}>
      <App />
    </MemoryRouter>,
  );
}

it("renders the captured playoff final on the results projector", async () => {
  open("/screen/results", "playoffs");
  expect(await screen.findByText("Day 214", { exact: true })).toBeTruthy();
  const score = await screen.findByRole("article");
  for (const text of ["MIL", "LAC", "112", "99"])
    expect(within(score).getByText(text)).toBeTruthy();
});

it("hides withheld postseason scores and waits for the League Office", async () => {
  open("/screen/results", "playoffs", true);
  expect(
    await screen.findByText(
      "Scores appear as the League Office releases the results.",
    ),
  ).toBeTruthy();
  expect(screen.queryByRole("article")).toBeNull();
  expect(screen.queryByText("112")).toBeNull();
});

it("shows the opening pick without a selection", async () => {
  open("/screen/draft", "draft");
  expect(await screen.findByText("Pick 1 · Round 1")).toBeTruthy();
  expect(screen.getByText("No selections announced.")).toBeTruthy();
  expect(screen.getByText("#2")).toBeTruthy();
});

it("shows the first selection and next pick on the clock", async () => {
  open("/screen/draft", "on-the-clock");
  expect(await screen.findByText("Pick 2 · Round 1")).toBeTruthy();
  expect(screen.getByText("AJ Dybantsa")).toBeTruthy();
  expect(screen.getByText("#3")).toBeTruthy();
});
