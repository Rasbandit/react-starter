// Template-owned. Accessibility: axe on every page in tests/pages.ts, at WCAG 2.2 AAA (contrast 7:1 for body text),
// with each page's dialogs, menus and suggestion lists opened too; and no console errors or uncaught exceptions while it loads.
// Every state is checked in the light theme, then the system setting turns dark in the open page and the color rules run
// again: nothing else depends on the theme. Rules a
// page lists under "axe" in debt.json (tests/support/debt.ts) are off for that page.
import { AxeBuilder } from "@axe-core/playwright";
import { expect, type Page, test } from "@playwright/test";
import { PAGES } from "./pages";
import { IS_LIGHT_ONLY, pageDebt } from "./support/debt";

const TAGS = ["wcag2a", "wcag2aa", "wcag2aaa", "wcag21a", "wcag21aa", "wcag22aa", "best-practice"];

/** The rules that read colors. */
const COLOR_RULES = ["color-contrast", "color-contrast-enhanced", "link-in-text-block"];

async function violations(
  page: Page,
  off: readonly string[],
  only: readonly string[] = [],
): Promise<string[]> {
  const axe = new AxeBuilder({ page })
    // Only violations are read, so axe need not describe every element that passed.
    .options({ resultTypes: ["violations"] })
    // axe can finish its report in a second, blank tab, which takes three times as long. Only a page with frames needs
    // it: without it axe skips frames from other sites.
    .setLegacyMode(page.frames().length === 1);
  const rules = only.filter((rule) => !off.includes(rule));
  if (only.length > 0 && rules.length === 0) {
    return [];
  }
  const { violations: found } = await (
    only.length > 0 ? axe.withRules(rules) : axe.withTags(TAGS).disableRules([...off])
  ).analyze();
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

const ground = (page: Page): Promise<string> =>
  page.evaluate(() => getComputedStyle(document.body).backgroundColor);

/** The page as it is now in both themes: every rule in light, the color rules in dark. */
async function inBothThemes(page: Page, off: readonly string[]): Promise<string[]> {
  const light = await violations(page, off);
  if (IS_LIGHT_ONLY) {
    return light;
  }
  const lightGround = await ground(page);
  await page.emulateMedia({ colorScheme: "dark" });
  await animationsDone(page);
  const follows = (await ground(page)) !== lightGround;
  const dark = await violations(page, off, COLOR_RULES);
  await page.emulateMedia({ colorScheme: "light" });
  await animationsDone(page);
  return [
    ...light,
    ...dark.map((v) => `dark theme: ${v}`),
    ...(follows ? [] : ["dark theme: the page's ground does not change with the system setting"]),
  ];
}

/** What opens over the page: axe checks each one open. */
const POPUPS =
  '[data-slot="dialog-trigger"], [data-slot="menu-trigger"], [data-slot="autocomplete-input"]:enabled';

/** Opens each dialog, menu and suggestion list in turn (one at a time), runs axe on it, and closes it. */
async function openEach(page: Page, off: readonly string[], i = 0): Promise<string[]> {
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
  const found = await inBothThemes(page, off);
  await page.keyboard.press("Escape");
  await animationsDone(page);
  return [...found.map((v) => `popup ${i}: ${v}`), ...(await openEach(page, off, i + 1))];
}

for (const { path } of PAGES) {
  const off = pageDebt(path).axe ?? [];
  test(`a11y ${path}`, async ({ page }) => {
    const errors: string[] = [];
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
    // One axe run per popup: a page with many needs longer than Playwright's 30 s.
    test.setTimeout(30_000 + (await page.locator(POPUPS).count()) * 10_000);
    expect(await inBothThemes(page, off), "axe (closed)").toEqual([]);
    expect(await openEach(page, off), "axe (popups open)").toEqual([]);
    expect(errors, "console").toEqual([]);
  });
}
