import { render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { MemoryRouter } from "react-router";
import { expect, it, vi } from "vitest";
import App from "../App";
import { api } from "../api/client";
import { playerSearchError } from "./player-search";

it("recovers a failed player page through the header without changing paths", async () => {
  const user = userEvent.setup();
  vi.spyOn(console, "error").mockImplementation(() => undefined);
  vi.spyOn(api, "players").mockResolvedValueOnce(
    {} as Awaited<ReturnType<typeof api.players>>,
  );
  render(
    <MemoryRouter initialEntries={["/players?q=bad"]}>
      <App />
    </MemoryRouter>,
  );
  await screen.findByText("Page unavailable");
  const search = screen.getByRole("searchbox", { name: "Search players" });
  await user.clear(search);
  await user.type(search, "Jayson{Enter}");
  expect(
    await screen.findByRole("link", { name: "Jayson Tatum" }),
  ).toBeTruthy();
  expect(screen.queryByText("Page unavailable")).toBeNull();
});

it("distinguishes a null byte from the UTF-8 limit", () => {
  expect(playerSearchError("J\0ay")).toMatch(/null character/);
  expect(playerSearchError("é".repeat(40))).toBeUndefined();
  expect(playerSearchError("é".repeat(40) + "a")).toMatch(/80 bytes/);
});
