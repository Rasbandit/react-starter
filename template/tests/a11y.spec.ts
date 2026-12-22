// Template-owned. Accessibility: axe on every page in tests/pages.ts, at WCAG 2.2 AAA (contrast 7:1 for body text),
// with each page's dialogs, menus and suggestion lists opened too; and no console errors or uncaught exceptions while it loads. Rules a
// page lists under "axe" in debt.json (tests/support/debt.ts) are off for that page.
import { AxeBuilder } from "@axe-core/playwright";
import { expect, type Page, test } from "@playwright/test";
import { PAGES } from "./pages";
import { pageDebt } from "./support/debt";

const TAGS = ["wcag2a", "wcag2aa", "wcag2aaa", "wcag21a", "wcag21aa", "wcag22aa", "best-practice"];

async function violations(page: Page, off: readonly string[]): Promise<string[]> {
  const { violations: found } = await new AxeBuilder({ page })
    // Only violations are read, so axe need not describe every element that passed.
    .options({ resultTypes: ["violations"] })
    .withTags(TAGS)
    .disableRules([...off])
    .analyze();
  return found.map(
    (v) => `${v.id}: ${v.help} (${v.nodes.map((n) => n.target.join(" ")).join(", ")})`,
  );
}

/** Waits for the page's finite animations and transitions (a dialog fading in): axe reads colors mid-fade otherwise. */
async function animationsDone(page: Page): Promise<void> {
  await page.evaluate(async () => {
    const running = document
      .getAnimations()
      .filter((a) => a.effect?.getComputedTiming().endTime !== Number.POSITIVE_INFINITY);
    await Promise.allSettled(running.map((a) => a.finished));
  });
}

/** What opens over the page: axe checks each one open. */
const POPUPS =
  '[data-slot="dialog-trigger"], [data-slot="menu-trigger"], [data-slot="autocomplete-input"]:enabled';

/** Every popup takes a whole axe run, so a page's popups are shared out over this many tabs, checked side by side. */
const TABS = 4;

/** Opens popup `i` and every `TABS`th after it (one at a time), runs axe on each, and closes it. */
async function openEach(page: Page, off: readonly string[], i: number): Promise<string[]> {
  const openers = page.locator(POPUPS);
  if (i >= (await openers.count())) {
    return [];
  }
  const opener = openers.nth(i);
  await opener.click();
  if ((await opener.getAttribute("data-slot")) === "autocomplete-input") {
    await opener.press("ArrowDown");
    await expect(opener).toHaveAttribute("aria-expanded", "true");
  }
  await animationsDone(page);
  const found = await violations(page, off);
  await page.keyboard.press("Escape");
  await animationsDone(page);
  return [...found.map((v) => `popup ${i}: ${v}`), ...(await openEach(page, off, i + TABS))];
}

/** Opens `path`, adding its console errors and uncaught exceptions to `errors`. */
async function load(page: Page, path: string, errors: string[]): Promise<void> {
  page.on("console", (m) => {
    if (m.type() === "error") {
      errors.push(`console error: ${m.text()} ${m.location().url}`);
    }
  });
  page.on("pageerror", (e) => {
    errors.push(`uncaught: ${e.message}`);
  });
  await page.goto(path);
  await page.waitForLoadState("networkidle");
  await animationsDone(page);
}

for (const { path } of PAGES) {
  const off = pageDebt(path).axe ?? [];
  test(`a11y ${path}`, async ({ context, page }) => {
    const errors: string[] = [];
    await load(page, path, errors);
    const popups = await page.locator(POPUPS).count();
    // One axe run per popup: a page with many needs longer than Playwright's 30 s.
    test.setTimeout(30_000 + popups * 10_000);
    expect(await violations(page, off), "axe (closed)").toEqual([]);
    const found = await Promise.all(
      Array.from({ length: Math.min(TABS, popups) }, async (_, first) => {
        const tab = first === 0 ? page : await context.newPage();
        if (tab !== page) {
          await load(tab, path, errors);
        }
        return openEach(tab, off, first);
      }),
    );
    expect(found.flat(), "axe (popups open)").toEqual([]);
    expect(errors, "console").toEqual([]);
  });
}
