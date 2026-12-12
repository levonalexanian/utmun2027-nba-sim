import { mkdir, mkdtemp } from "node:fs/promises";
import { join } from "node:path";
import {
  expect,
  test,
  type Locator,
  type Page,
  type Response,
} from "@playwright/test";

export const exact = { exact: true };

export function officeToken() {
  const token = process.env.E2E_ADMIN_TOKEN;
  if (!token)
    throw new Error("The browser suite requires a League Office test token.");
  return token;
}

export function button(page: Page | Locator, name: string | RegExp) {
  return page.getByRole("button", { name, ...exact });
}

export function panel(page: Page, name: string) {
  return page
    .locator("section")
    .filter({ has: page.getByRole("heading", { name, ...exact }) });
}

let shots: Promise<string> | undefined;

export async function shot(page: Page, filename: string) {
  const directory = process.env.E2E_SHOTS;
  if (!directory) return;
  shots ??= mkdir(directory, { recursive: true }).then(() =>
    mkdtemp(join(directory, "conference-")),
  );
  const path = join(await shots, test.info().testId);
  await mkdir(path, { recursive: true });
  await page.screenshot({ path: join(path, filename + ".png") });
}

export async function confirm(
  page: Page,
  label: string,
  phrase?: string,
  reason?: [string, string],
) {
  const dialog = page.getByRole("dialog");
  await expect(dialog).toBeVisible();
  if (phrase)
    await dialog.getByLabel("Type " + phrase + " to continue").fill(phrase);
  if (reason) await dialog.getByLabel(reason[0]).fill(reason[1]);
  await button(dialog, label).click();
}

function officeMatch(
  origin: string,
  response: Response,
  route: string,
  method: string,
) {
  const url = new URL(response.url());
  return (
    origin === url.origin &&
    url.pathname === "/api/admin" + route &&
    response.request().method() === method
  );
}

async function officeBody<T>(response: Response, status: number): Promise<T> {
  const { pathname } = new URL(response.url());
  const label = response.request().method() + " " + pathname;
  const text = (await response.body()).toString("utf8");
  expect(response.status(), `${label}: ${text.slice(0, 500)}`).toBe(status);
  try {
    return JSON.parse(text) as T;
  } catch {
    throw new Error(`${label} returned invalid JSON: ${text.slice(0, 500)}`);
  }
}

export async function officeResponse<T>(
  page: Page,
  route: string,
  action: () => Promise<unknown>,
  { method = "POST", status = 200 }: { method?: string; status?: number } = {},
): Promise<T> {
  const origin = new URL(page.url()).origin;
  const [body] = await Promise.all([
    page
      .waitForResponse(
        (response) => officeMatch(origin, response, route, method),
        { timeout: 15_000 },
      )
      .then((response) => officeBody<T>(response, status)),
    action(),
  ]);
  return body;
}

export async function officeGet<T>(page: Page, route: string): Promise<T> {
  const response = await page.request.get("/api/admin" + route, {
    headers: { Authorization: "Bearer " + officeToken() },
  });
  expect(response.status(), "GET /api/admin" + route).toBe(200);
  return (await response.json()) as T;
}

export async function phase(
  page: Page,
  year: number,
  name: string,
  timeout = 10_000,
) {
  const strip = page.locator(".status-strip");
  await expect(strip).toContainText(
    String(year) + "–" + String(year + 1).slice(-2),
  );
  await expect(strip.getByText(name, exact)).toBeVisible({ timeout });
}

export async function advance(page: Page, year: number, name: string) {
  await page.goto("/office");
  await button(page, "Advance phase").click();
  await officeResponse(page, "/phase/advance", () =>
    confirm(page, "Advance phase", "ADVANCE"),
  );
  await phase(page, year, name);
}

export async function publicRead<T>(
  page: Page,
  url: string,
  apiPath: string,
): Promise<T> {
  const response = await page.context().request.get(apiPath);
  if (response.status() !== 200) {
    throw new Error(
      `GET ${apiPath} returned ${String(response.status())}: ${(await response.text()).slice(0, 500)}`,
    );
  }
  const current = page.url();
  if (current === "about:blank" || new URL(url, current).href !== current)
    await page.goto(url);
  return (await response.json()) as T;
}
