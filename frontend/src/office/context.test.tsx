import { act, cleanup, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { api } from "../api/client";
import { StatusProvider } from "../ui/status";
import { OfficeProvider, useOfficeAction } from "./context";

function Editor() {
  const action = useOfficeAction();
  return <main tabIndex={-1} id="office-main">
    <button type="button" onClick={() => void action.run(async () => ({ auditId: 1, undoable: true, data: {} }), "Saved.")}>Apply change</button>
  </main>;
}

afterEach(() => {
  cleanup();
  vi.useRealTimers();
});

async function saved() {
  vi.useFakeTimers();
  render(<StatusProvider><OfficeProvider api={api.office("fixture")} header={null}><Editor /></OfficeProvider></StatusProvider>);
  const trigger = screen.getByRole("button", { name: "Apply change" });
  trigger.focus();
  await act(async () => { fireEvent.click(trigger); });
  return trigger;
}

it("keeps the Undo toast visible while focused and restores focus when dismissed", async () => {
  const trigger = await saved();
  const undo = screen.getByRole("button", { name: "Undo" });
  act(() => undo.focus());
  act(() => vi.advanceTimersByTime(15_000));
  expect(document.activeElement).toBe(undo);
  expect(screen.getByText("Saved.")).toBeTruthy();
  const dismiss = screen.getByRole("button", { name: "Dismiss" });
  act(() => dismiss.focus());
  fireEvent.click(dismiss);
  expect(document.activeElement).toBe(trigger);
  expect(screen.queryByText("Saved.")).toBeNull();
});

it("dismisses an unattended toast after ten seconds", async () => {
  await saved();
  act(() => vi.advanceTimersByTime(9_999));
  expect(screen.getByText("Saved.")).toBeTruthy();
  act(() => vi.advanceTimersByTime(1));
  expect(screen.queryByText("Saved.")).toBeNull();
});
