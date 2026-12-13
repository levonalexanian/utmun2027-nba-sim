import { OfficeQueryView } from "./query-view";
import { act, fireEvent, render, screen, within } from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { ApiError } from "../api/transport";
import { createClient, type OfficeApi } from "../api/create-client";
import { api } from "../api/client";
import { StatusProvider } from "../ui/status";
import { OfficeProvider, useOfficeAction, useOfficeQuery } from "./context";

function Editor() {
  const action = useOfficeAction();
  return (
    <main tabIndex={-1} id="office-main">
      <button
        type="button"
        onClick={() =>
          void action.run(
            () => Promise.resolve({ auditId: 1, undoable: true, data: {} }),
            "Saved.",
          )
        }
      >
        Apply change
      </button>
    </main>
  );
}

afterEach(() => {
  vi.useRealTimers();
});

async function saved(office = api.office("fixture")) {
  vi.useFakeTimers();
  render(
    <StatusProvider>
      <OfficeProvider api={office} header={null}>
        <Editor />
      </OfficeProvider>
    </StatusProvider>,
  );
  const trigger = screen.getByRole("button", { name: "Apply change" });
  trigger.focus();
  await act(() => {
    fireEvent.click(trigger);
    return Promise.resolve();
  });
  return trigger;
}

it("keeps the Undo toast visible while focused and restores focus when dismissed", async () => {
  const trigger = await saved();
  const undo = screen.getByRole("button", { name: "Undo" });
  act(() => {
    undo.focus();
  });
  act(() => {
    vi.advanceTimersByTime(15_000);
  });
  expect(document.activeElement).toBe(undo);
  expect(screen.getByText("Saved.")).toBeTruthy();
  const dismiss = screen.getByRole("button", { name: "Dismiss" });
  act(() => {
    dismiss.focus();
  });
  fireEvent.click(dismiss);
  expect(document.activeElement).toBe(trigger);
  expect(screen.queryByText("Saved.")).toBeNull();
});

it("dismisses an unattended toast after ten seconds", async () => {
  await saved();
  act(() => {
    vi.advanceTimersByTime(9_999);
  });
  expect(screen.getByText("Saved.")).toBeTruthy();
  act(() => {
    vi.advanceTimersByTime(1);
  });
  expect(screen.queryByText("Saved.")).toBeNull();
});

it.each(["success", "stale", "busy"])(
  "settles a keyboard Undo with a %s response",
  async (outcome) => {
    const office = api.office("fixture");
    const undo = vi.spyOn(office, "undo");
    if (outcome === "success") {
      undo.mockResolvedValue({
        data: await api.status(),
        auditId: 2,
        undoable: true,
      });
    } else
      undo.mockRejectedValue(
        new ApiError(
          "Unavailable",
          409,
          outcome === "busy" ? "SIMULATION_BUSY" : "STALE_UNDO",
        ),
      );
    const origin = await saved(office);
    const button = screen.getByRole("button", { name: "Undo" });
    await act(() => {
      button.focus();
      fireEvent.click(button);
      return Promise.resolve();
    });
    expect(undo).toHaveBeenCalledWith(1);
    expect(document.activeElement).toBe(outcome === "busy" ? button : origin);
    expect(Boolean(screen.queryByRole("button", { name: "Undo" }))).toBe(
      outcome === "busy",
    );
    if (outcome === "success")
      expect(screen.getByText("Change undone.")).toBeTruthy();
    else
      expect(
        screen.getByText("Unavailable").closest('[role="alert"]'),
      ).toBeTruthy();
  },
);

it("keeps delayed Undo failures visible without stealing focus", async () => {
  const office = api.office("fixture");
  let reject!: (error: Error) => void;
  vi.spyOn(office, "undo").mockImplementation(
    () =>
      new Promise((_, fail) => {
        reject = fail;
      }),
  );
  const origin = await saved(office);
  const button = screen.getByRole("button", { name: "Undo" });
  await act(() => {
    button.focus();
    fireEvent.click(button);
    return Promise.resolve();
  });
  expect(screen.getByRole("button", { name: "Dismiss" })).toHaveProperty(
    "disabled",
    true,
  );
  await act(() => {
    origin.focus();
    reject(new Error("Could not undo."));
    return Promise.resolve();
  });
  expect(
    screen.getByText("Could not undo.").closest('[role="alert"]'),
  ).toBeTruthy();
  expect(document.activeElement).toBe(origin);
});

it("checks the audit after a stalled write without replaying it", async () => {
  const requests: string[] = [];
  const office: OfficeApi = createClient(<T,>(path: string) => {
    requests.push(path);
    if (path.endsWith("/audit")) return Promise.resolve({ entries: [] } as T);
    return new Promise<T>(() => undefined);
  }).office("fixture");
  await saved(office);
  fireEvent.click(screen.getByRole("button", { name: "Undo" }));
  await act(async () => {
    await vi.advanceTimersByTimeAsync(30_001);
  });
  expect(requests).toEqual(["/admin/audit/1/undo", "/admin/audit"]);
  expect(screen.getByRole("alert").textContent).toContain(
    "may have been saved",
  );
  expect(screen.getByRole("button", { name: "Dismiss" })).toHaveProperty(
    "disabled",
    false,
  );
});

it("offers a single retry after thirty seconds of failed polls", async () => {
  vi.useFakeTimers();
  const load = vi
    .fn()
    .mockResolvedValueOnce("Current")
    .mockRejectedValue(new Error("Disconnected"));
  function Poll() {
    const query = useOfficeQuery<string>("test-poll", load, 1000);
    return (
      <OfficeQueryView query={query}>
        {(value) => <p>{value}</p>}
      </OfficeQueryView>
    );
  }
  render(
    <StatusProvider>
      <OfficeProvider api={api.office("fixture")} header={null}>
        <main>
          <Poll />
        </main>
      </OfficeProvider>
    </StatusProvider>,
  );
  await act(async () => {
    await vi.advanceTimersByTimeAsync(32_000);
  });
  const main = within(screen.getByRole("main"));
  expect(main.getByText("Current")).toBeTruthy();
  expect(main.getByRole("alert").textContent).toMatch(
    /Showing the last available data.*Disconnected/,
  );
  expect(main.getByRole("button", { name: "Retry" })).toBeTruthy();
});
