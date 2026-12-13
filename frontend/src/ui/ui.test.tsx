import { render, screen, within } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { describe, expect, it } from "vitest";
import { teamColor, teams } from "../teams";
import regular from "../api/fixtures/regular.json";
import { DataTable, TeamChip } from "./ui";

describe("Scorebug primitives", () => {
  it("labels the team chip and keeps every palette pair above 4.5:1", () => {
    render(<TeamChip abbr="SEA" />);
    expect(
      screen.getByText("SEA").style.getPropertyValue("--team-primary"),
    ).toBe(teams.SEA.primary);
    expect(screen.getByText("SEA").style.getPropertyValue("--team-on")).toBe(
      teams.SEA.onPrimary,
    );
    render(<TeamChip abbr="constructor" />);
    expect(
      screen.getByText("constructor").style.getPropertyValue("--team-primary"),
    ).toBe("");
    function luminance(hex: string) {
      const channels = hex.slice(1).match(/../g) ?? [];
      const [r, g, b] = channels.map((value) => {
        const input = Number.parseInt(value, 16) / 255;
        return input <= 0.04045
          ? input / 12.92
          : ((input + 0.055) / 1.055) ** 2.4;
      });
      if (r === undefined || g === undefined || b === undefined)
        throw new Error("Invalid palette color: " + hex);
      return 0.2126 * r + 0.7152 * g + 0.0722 * b;
    }
    const abbreviations = regular.teams.teams.map(
      ({ abbreviation }) => abbreviation,
    );
    expect(new Set(abbreviations).size).toBe(32);
    expect(Object.keys(teams).sort()).toEqual(abbreviations.sort());
    for (const [abbr, palette] of Object.entries(teams)) {
      expect(teamColor(abbr)).toBe(palette);
      const { primary, onPrimary } = palette;
      const foreground = luminance(onPrimary);
      const background = luminance(primary);
      const ratio =
        (Math.max(foreground, background) + 0.05) /
        (Math.min(foreground, background) + 0.05);
      expect(ratio, abbr).toBeGreaterThanOrEqual(4.5);
    }
  });

  it("sorts numeric columns accessibly and leaves missing statistics last", async () => {
    const user = userEvent.setup();
    render(
      <DataTable
        caption="Standings"
        rows={[
          { name: "Boston", wins: 8 },
          { name: "New York", wins: 10 },
          { name: "Toronto", wins: null },
        ]}
        rowKey={(row) => row.name}
        columns={[
          {
            id: "team",
            label: "Team",
            rowHeader: true,
            cell: (row) => row.name,
          },
          {
            id: "wins",
            label: "Wins",
            numeric: true,
            pinned: true,
            rowHeader: false,
            cell: (row) => row.wins ?? "–",
            sort: (row) => row.wins,
          },
        ]}
      />,
    );
    const table = screen.getByRole("table", { name: "Standings" });
    const button = within(table).getByRole("button", { name: "Wins" });
    await user.click(button);
    expect(
      within(table)
        .getByRole("columnheader", { name: "Wins" })
        .getAttribute("aria-sort"),
    ).toBe("descending");
    expect(
      within(table)
        .getAllByRole("rowheader")
        .map((row) => row.textContent),
    ).toEqual(["New York", "Boston", "Toronto"]);
    await user.click(button);
    expect(
      within(table)
        .getByRole("columnheader", { name: "Wins" })
        .getAttribute("aria-sort"),
    ).toBe("ascending");
    expect(
      within(table)
        .getAllByRole("rowheader")
        .map((row) => row.textContent),
    ).toEqual(["Boston", "New York", "Toronto"]);
  });
});
