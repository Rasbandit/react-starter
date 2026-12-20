// Template-owned. Section fit (skill: section-fit): every page in tests/pages.ts at every screen size. Each box (a
// Section with height "screen" marks its content data-fit) must fit the screen once in view, clear of `avoid`, and the
// page must not scroll sideways. An AppShell's nav links sit on one row, the current one in view. A page with "fit": true in debt.json
// (tests/support/debt.ts) is skipped.
import { expect, test } from "@playwright/test";
import { PAGES } from "./pages";
import { pageDebt } from "./support/debt";
import { checkPage, device, SIZES } from "./support/fit";

for (const size of SIZES) {
  test.describe(`fit ${size[0]}x${size[1]}`, () => {
    test.use(device(size));
    for (const check of PAGES.filter((p) => pageDebt(p.path).fit !== true)) {
      test(check.path, async ({ page }) => {
        expect(await checkPage(page, check), "section fit").toEqual([]);
        const tops = await page
          .locator('[data-ui="shell-nav"] [data-ui="link"]')
          .evaluateAll((links) => links.map((a) => Math.round(a.getBoundingClientRect().top)));
        expect(new Set(tops).size, "AppShell nav links wrap").toBeLessThanOrEqual(1);
        const hidden = await page.locator('[data-ui="shell-nav"]').evaluateAll((navs) =>
          navs.flatMap((nav) => {
            const current = nav.querySelector('[aria-current="page"]');
            const box = nav.getBoundingClientRect();
            const link = current?.getBoundingClientRect();
            const shows = link === undefined || (link.left >= box.left && link.right <= box.right);
            return shows ? [] : [current?.textContent ?? ""];
          }),
        );
        expect(hidden, "AppShell current nav link scrolled out of view").toEqual([]);
      });
    }
  });
}
