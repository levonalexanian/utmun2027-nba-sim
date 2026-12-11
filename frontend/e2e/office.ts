import { mkdir } from "node:fs/promises";
import { join } from "node:path";
import { expect, type Locator, type Page } from "@playwright/test";

export const exact = { exact: true };

export function button(page: Page | Locator, name: string | RegExp) {
  return page.getByRole("button", { name, ...exact });
}

export function panel(page: Page, name: string) {
  return page.locator("section").filter({ has: page.getByRole("heading", { name, ...exact }) });
}

export async function shot(page: Page, filename: string) {
  const directory = process.env.E2E_SHOTS;
  if (!directory) return;
  await mkdir(directory, { recursive: true });
  await page.screenshot({ path: join(directory, filename + ".png") });
}

export async function confirm(page: Page, label: string, phrase?: string, reason?: [string, string]) {
  const dialog = page.getByRole("dialog");
  await expect(dialog).toBeVisible();
  if (phrase) await dialog.getByLabel("Type " + phrase + " to continue").fill(phrase);
  if (reason) await dialog.getByLabel(reason[0]).fill(reason[1]);
  await button(dialog, label).click();
}

export async function officeResponse<T>(
  page: Page,
  route: string | RegExp,
  action: () => Promise<unknown>,
  { method = "POST", status }: { method?: string; status?: number } = {},
): Promise<T> {
  const [{ response, body }] = await Promise.all([
    page.waitForResponse((response) => {
      const path = new URL(response.url()).pathname.replace(/^\/api\/admin/, "");
      return response.request().method() === method && (typeof route === "string" ? path === route : route.test(path));
    }, { timeout: 15_000 }).then(async (response) => ({ response, body: await response.json() })),
    action(),
  ]);
  if (status === undefined) expect(response.ok(), JSON.stringify(body.error ?? {})).toBe(true);
  else expect(response.status(), JSON.stringify(body)).toBe(status);
  return body;
}

export async function phase(page: Page, year: number, name: string) {
  const strip = page.locator(".status-strip");
  await expect(strip).toContainText(year + "–" + String(year + 1).slice(-2));
  await expect(strip.getByText(name, exact)).toBeVisible();
}

export async function advance(page: Page, year: number, name: string) {
  await page.goto("/office");
  await button(page, "Advance phase").click();
  await officeResponse(page, "/phase/advance", () => confirm(page, "Advance phase", "ADVANCE"));
  await phase(page, year, name);
}

export async function publicRead<T>(page: Page, url: string, apiPath: string): Promise<T> {
  // Stop the previous view polling before observing the new navigation.
  await page.goto("about:blank");
  const [body] = await Promise.all([
    page.waitForResponse((value) => new URL(value.url()).pathname === apiPath && value.status() === 200, { timeout: 15_000 })
      .then((response) => response.json()),
    page.goto(url),
  ]);
  return body;
}
