// Template-owned. Section fit, for Playwright specs (skill: section-fit). A section fits when, at every size in SIZES,
// its content box is inside the viewport and clear of what it must not cover (a sticky header, the section's artwork).
import type { Page } from "@playwright/test";

/**
 * Screen sizes every section must fit: small phones up to a laptop, [width, height] in CSS px. Phone heights are what
 * the page gets with the browser's bars showing (Playwright draws no browser chrome): 412x813 is a Pixel 8 Pro in
 * Chrome with its address bar, status and navigation bars; 448x819 a large phone the same way.
 */
export const SIZES: readonly (readonly [number, number])[] = [
  [360, 640],
  [375, 667],
  [393, 780],
  [412, 813],
  [414, 896],
  [448, 819],
  [768, 1024],
  [1280, 720],
  [1440, 900],
];

/** Phone-like contexts (touch, mobile viewport) at or below this width. */
const PHONE_MAX = 800;

/** Playwright `test.use()` options for one size. */
export function device([width, height]: readonly [number, number]) {
  return {
    viewport: { width, height },
    isMobile: width <= PHONE_MAX,
    hasTouch: width <= PHONE_MAX,
  };
}

/** Space use: off centre past `skew` of the height, cramped under `tight` px, loose past `loose` of it. */
interface Balance {
  readonly skew: number;
  readonly tight: number;
  readonly loose: number;
}

const BALANCE: Balance = { skew: 0.08, tight: 8, loose: 0.35 };

/**
 * One page's check. Scrolling (most pages): leave out `stops`; each `box` is scrolled into view and must fit the
 * screen, clear of `avoid`, with no sideways scroll. Staged (slides, pinned scenes, wizards): `stops` names the controls
 * that move between screens; each is clicked in turn and the boxes then showing are measured where they stand, space
 * use included (off centre, cramped, large empty space between each box and `bounds`, default `avoid`, and the
 * screen's edges). `enter` clicks past a splash first. `enterMs` and `settleMs`: how long the boxes must hold still
 * (their animations done) before they are measured. `balance: false` where a design means uneven space.
 */
export interface PageCheck {
  readonly path: string;
  readonly box: string;
  readonly avoid?: string;
  readonly bounds?: string;
  readonly balance?: false | Balance;
  readonly enter?: string;
  readonly enterMs?: number;
  readonly stops?: string;
  readonly settleMs?: number;
}

interface Selection {
  readonly box: string;
  readonly avoid: string;
  readonly bounds: string;
  readonly scroll: boolean;
}

interface Rect {
  readonly top: number;
  readonly bottom: number;
  readonly left: number;
  readonly right: number;
}

/** What the page reports for one box: where it is, what it must not cover, and what bounds it. */
interface Seen {
  readonly name: string;
  readonly rect: Rect;
  readonly avoid: readonly { readonly name: string; readonly rect: Rect }[];
  readonly near: readonly Rect[];
}

interface Snapshot {
  /** The page's full width: wider than the screen means it scrolls sideways. */
  readonly scrollWidth: number;
  readonly width: number;
  readonly height: number;
  readonly boxes: readonly Seen[];
}

/** Waits until the visible boxes have held still for `ms` (animations done), up to 30 s. */
async function settle(page: Page, box: string, ms: number): Promise<void> {
  await page.evaluate(() => {
    sessionStorage.removeItem("fit-rects");
  });
  await page.waitForFunction(
    ({ sel, hold }) => {
      const now = JSON.stringify(
        [...document.querySelectorAll(sel)].map((el) => el.getBoundingClientRect()),
      );
      if (sessionStorage.getItem("fit-rects") !== now) {
        sessionStorage.setItem("fit-rects", now);
        sessionStorage.setItem("fit-since", String(performance.now()));
        return false;
      }
      return performance.now() - Number(sessionStorage.getItem("fit-since")) >= hold;
    },
    { sel: box, hold: ms },
    { polling: 100, timeout: 30_000 },
  );
}

/** Runs in the page (page.evaluate sends its source), so it names nothing outside itself. */
function collect({ box, avoid, bounds, scroll }: Selection): Snapshot {
  // Helpers as methods: they are sent to the page inside this function, so they cannot live at module scope.
  const dom = {
    all(sel: string): Element[] {
      const found = sel === "" ? [] : [...document.querySelectorAll(sel)];
      return found.filter((el) =>
        el.checkVisibility({ opacityProperty: true, visibilityProperty: true }),
      );
    },
    name(el: Element): string {
      return (
        el.getAttribute("aria-label") ??
        el.querySelector("h1,h2,h3")?.textContent.trim().slice(0, 30) ??
        el.tagName.toLowerCase()
      );
    },
    rect(el: Element): Rect {
      const { top, bottom, left, right } = el.getBoundingClientRect();
      return { top, bottom, left, right };
    },
  };
  const boxes = dom.all(box).map((b): Seen => {
    if (scroll) {
      b.scrollIntoView({ block: "center", behavior: "instant" });
    }
    const apart = (el: Element) => !(el.contains(b) || b.contains(el));
    return {
      name: dom.name(b),
      rect: dom.rect(b),
      avoid: dom
        .all(avoid)
        .filter((el) => apart(el))
        .map((el) => ({ name: dom.name(el), rect: dom.rect(el) })),
      near: dom
        .all(bounds)
        .filter((el) => apart(el))
        .map((el) => dom.rect(el)),
    };
  });
  return {
    scrollWidth: document.documentElement.scrollWidth,
    width: innerWidth,
    height: innerHeight,
    boxes,
  };
}

const across = (r: Rect, s: Rect) => Math.min(r.right, s.right) - Math.max(r.left, s.left) > 1;
const overlap = (r: Rect, s: Rect) =>
  Math.round(Math.min(r.bottom, s.bottom) - Math.max(r.top, s.top));

/** Space use between a box and what bounds it above and below (or the screen's edges). */
function space(seen: Seen, height: number, rule: Balance): string[] {
  const r = seen.rect;
  const near = seen.near.filter((s) => across(r, s));
  const above = Math.round(
    r.top - Math.max(0, ...near.filter((s) => s.bottom <= r.top + 1).map((s) => s.bottom)),
  );
  const below = Math.round(
    Math.min(height, ...near.filter((s) => s.top >= r.bottom - 1).map((s) => s.top)) - r.bottom,
  );
  const gaps = `${above}px above, ${below}px below`;
  if (Math.abs(above - below) > rule.skew * height) {
    return [`${seen.name}: off centre in its space (${gaps})`];
  }
  if (Math.min(above, below) < rule.tight) {
    return [`${seen.name}: cramped (${gaps})`];
  }
  return above + below > rule.loose * height ? [`${seen.name}: large empty space (${gaps})`] : [];
}

/**
 * Findings for one snapshot. `screen` is the width the test set: a phone browser zooms out to show a page wider than
 * its screen, so the page's own innerWidth would grow with the overflow and hide it.
 */
function judge(raw: Snapshot, screen: number, balance: false | Balance): string[] {
  const width = Math.min(raw.width, screen);
  const { height } = raw;
  const wide = raw.scrollWidth - width;
  const page = wide > 0 ? [`page: scrolls sideways by ${wide}px`] : [];
  return [
    ...page,
    ...raw.boxes.flatMap((seen) => {
      const r = seen.rect;
      const over = Math.round(Math.max(r.bottom - height, -r.top, r.right - width, -r.left));
      const covers = seen.avoid
        .filter((a) => across(r, a.rect) && overlap(r, a.rect) > 1)
        .map((a) => `${seen.name}: covers ${a.name} by ${overlap(r, a.rect)}px`);
      const off = over > 0 ? [`${seen.name}: off screen by ${over}px`] : [];
      return [
        ...off,
        ...covers,
        ...(balance !== false && over <= 0 ? space(seen, height, balance) : []),
      ];
    }),
  ];
}

/** Lines for every problem on one page; empty when all is well. */
export async function checkPage(page: Page, check: PageCheck): Promise<string[]> {
  const {
    path,
    enter,
    enterMs = 1000,
    stops,
    settleMs = 600,
    box,
    avoid = "",
    balance = BALANCE,
  } = check;
  const sel: Selection = { box, avoid, bounds: check.bounds ?? avoid, scroll: stops === undefined };
  const screen = page.viewportSize()?.width ?? Number.POSITIVE_INFINITY;
  await page.goto(path);
  if (enter !== undefined) {
    await page.locator(enter).click({ timeout: 30_000 });
    await settle(page, box, enterMs);
  }
  if (stops === undefined) {
    // A scrolling page: each box is brought into view, so where it sits on screen says nothing about balance.
    return judge(await page.evaluate(collect, sel), screen, false);
  }
  const count = await page.locator(stops).count();
  // One stop after another: each move must finish before the next starts.
  const visit = async (i: number): Promise<string[]> => {
    if (i >= count) {
      return [];
    }
    await page.locator(stops).nth(i).click();
    await settle(page, box, settleMs);
    const here = judge(await page.evaluate(collect, sel), screen, balance).map(
      (line) => `stop ${i}: ${line}`,
    );
    return [...here, ...(await visit(i + 1))];
  };
  return visit(0);
}
