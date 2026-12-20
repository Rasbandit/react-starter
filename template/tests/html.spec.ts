// Template-owned. Rendered HTML and links, for every page in tests/pages.ts: the DOM React produced must pass
// html-validate (recommended, document and a11y rules), and every same-site link must load (no 404) and every
// #fragment must name an element on its page. Off-site links are not fetched. Debt (debt.json, tests/support/debt.ts):
// rules a page lists under "html" are off for it; "links": true skips its link check.
import { expect, type Page, test } from "@playwright/test";
import { HtmlValidate } from "html-validate";
import { PAGES } from "./pages";
import { pageDebt } from "./support/debt";

const validator = new HtmlValidate({
  extends: ["html-validate:recommended", "html-validate:document", "html-validate:a11y"],
  rules: {
    "heading-level": ["error", { allowMultipleH1: false, minInitialRank: "h1" }],
    "unique-landmark": "error",
    // The DOM is serialized by the browser (crossorigin="", whitespace), not written by hand.
    "attribute-empty-style": "off",
    "attribute-boolean-style": "off",
    "no-trailing-whitespace": "off",
    "void-style": "off",
    // Vite's assets are same-origin; SRI is for files from other hosts.
    "require-sri": "off",
    // ui-sdk hides its native form inputs with inline styles; app code cannot set one (oxlint forbids the prop).
    "no-inline-style": "off",
  },
});

async function rendered(page: Page, path: string): Promise<string> {
  await page.goto(path);
  await page.waitForLoadState("networkidle");
  return page.content();
}

for (const { path } of PAGES) {
  const debt = pageDebt(path);
  const off = Object.fromEntries((debt.html ?? []).map((rule) => [rule, "off" as const]));
  test(`html ${path}`, async ({ page }) => {
    const report = await validator.validateString(await rendered(page, path), path, {
      rules: off,
    });
    const lines = report.results.flatMap((r) =>
      r.messages.map((m) => `${m.ruleId}: ${m.message} (line ${m.line})`),
    );
    expect(lines, "html-validate").toEqual([]);
  });

  test(`links ${path}`, async ({ page, request }) => {
    test.skip(debt.links === true, "links: debt.json");
    await rendered(page, path);
    const hrefs = await page
      .locator("a[href]")
      .evaluateAll((links) => links.map((a) => a.getAttribute("href") ?? ""));
    const here = new URL(page.url());
    const same = [...new Set(hrefs)]
      .map((h) => new URL(h, here))
      .filter((u) => u.origin === here.origin);
    const broken = await Promise.all(
      same.map(async (u) => {
        const res = await request.get(u.pathname + u.search);
        if (!res.ok()) {
          return `broken link: ${u.pathname} (${res.status()})`;
        }
        if (u.hash === "" || u.pathname !== here.pathname) {
          return "";
        }
        const found = await page.locator(`[id="${decodeURIComponent(u.hash.slice(1))}"]`).count();
        return found > 0 ? "" : `no element for ${u.hash}`;
      }),
    );
    expect(
      broken.filter((b) => b !== ""),
      "links",
    ).toEqual([]);
  });
}
