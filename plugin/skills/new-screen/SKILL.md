---
name: new-screen
description: Add a page or screen section from existing src/ui components. Use when the app needs a new page or a new block of content.
---

1. Read `docs/brief.md`, `docs/taste.md` and the gallery.
2. Build it from `src/ui` components only: `Section` (with `label`, and `height="screen"` for a screen that must fit), `Stack` and `Row` for layout, then content components. No raw elements, `className` or `style` (`just lint`).
3. Something missing: a variant or component in the starter's `src/ui` (skills: `add-component`, `promote-pattern`), never a local workaround.
4. A new page: with a client-side router, its address in `src/routes.ts` and its screen in the router's `Record<Route, ...>` (a parameter also needs an example address in `tests/pages.ts`). Without one, an HTML entry beside `index.html`, in `build.rolldownOptions.input` (`vite.config.ts`) and in `tests/pages.ts`.
   Data from a server: answer it in the stub API plugin too, so the browser checks see the page filled.
5. Run `just check`, then `visual-check`.

## Writing for people
- Answer first: the first sentence says what this is and what to do.
- Concrete facts over adjectives: numbers, names, dates.
- Labels say what a control does ("Save changes"), links name the destination.
- Copy lives in one place (a module or `src/config.ts` for settings), never typed twice.
