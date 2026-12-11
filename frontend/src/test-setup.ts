import { beforeAll, expect, vi } from "vitest";

vi.stubGlobal("scrollTo", () => {});

beforeAll(() => {
  if (!expect.getState().testPath?.endsWith("/src/office/workflows.test.tsx")) return;
  Object.defineProperties(HTMLDialogElement.prototype, {
    showModal: { configurable: true, value(this: HTMLDialogElement) { this.open = true; } },
    close: { configurable: true, value(this: HTMLDialogElement) { this.open = false; } },
  });
});
