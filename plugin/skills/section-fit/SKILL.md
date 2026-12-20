---
name: section-fit
description: Check and fix that every section of a page fits every screen size, section by section. Use when building or changing a full-screen or staged layout, when text is cut off, overlaps artwork or runs off a phone screen, or before showing or shipping. Triggers on "does this fit on mobile", "it flows off", "covering the image", "check all screen sizes".
---

A section fits when, at every size in the matrix, its content box is inside the viewport, clear of what it must not cover (a sticky header, artwork), and the page does not scroll sideways.

## Rules for building it so it holds
1. Sections size themselves: a card takes the height its text needs; artwork shrinks into what is left (a grid row of `minmax(0, 1fr)` in the component's CSS). Never a fixed share of the height.
2. Type that scales with width is also capped by height (`min(…vw, …svh)` in a token).
3. Use `svh` for screen heights (mobile browser bars) and safe-area insets at the edges.
4. Short screens drop secondary content before shrinking body text below 16px.
5. If it still cannot fit, shorten the copy. Ask before rewriting the owner's words.

## The check
`tests/fit.spec.ts` (template-owned) runs every page in `tests/pages.ts` (project-owned) at every size in `SIZES` (`tests/support/fit.ts`, small phones to a laptop). A `Section` with `height="screen"` marks its content `data-fit`; each entry in `PAGES`:
- **Scrolling** (most pages): `{ path, box: "[data-fit]", avoid }`. Each box is scrolled into view and must fit, clear of `avoid`.
- **Staged** (slides, wizards, pinned scenes): add `stops`, the controls that move between screens. Boxes are measured where they stand at each stop, space use too: `off centre`, `cramped` or `large empty space` against `bounds` (default `avoid`) and the screen edges. Optional: `enter`, `enterMs`, `settleMs`, `balance` (`{ skew, loose, tight }` or `false`).

`just build && just browser` runs it with the other browser checks; `just check`, pre-push CI, too.

Space findings are prompts to look, not proof. Then judge by eye what numbers miss: uneven gaps, a heading that leaves half its line empty, items bunched at one end, canvas art the check cannot see.

## What to run
- One section: `just build && playwright test -c .config/playwright.config.ts -g "fit 360x640"` and the two or three worst sizes.
- Before showing or shipping: `just browser`.

## The pass
One section at a time; do not batch fixes across sections.
1. Run the spec for the list of failures.
2. For each failing section: screenshot at the failing size, fix the cause with the rules above (in `src/ui` CSS or tokens), rerun that test.
3. Look at passing sections too, for layout: even gaps, related items close, no orphan words.
4. Finish with a full run. Screenshot diffs stay out: this measures boxes.
