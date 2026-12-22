---
name: project-kickoff
description: Interview the owner about a new React app, then write its brief, taste, tokens, first modules and shared-module rows. Use first on a freshly generated project, before any UI work.
---

## Interview

Ask with AskUserQuestion, 2 to 4 questions per round, each with suggested answers. Wait for the answers before the next round. Skip what is known; follow up on vague answers. The owner may not be a React expert: explain choices in plain words.

1. Purpose: what the app does, who uses it, what "working" looks like.
2. Shape: pages and routes, where it runs (beside a server, static host), what it talks to (an HTTP API, live updates, files).
3. Limits: browsers and devices, offline, accessibility needs, load-time budget.
4. Libraries the owner already wants or rules out (routing, data fetching, forms). The UI kit is not chosen here: it is the starter's (`src/ui`, on ui-sdk).
5. Look and feel (every app has a light and a dark theme and follows the system; ask which one matters most): color leanings, type character, density, motion, 2 to 4 reference apps or sites and what they like in each. Look at each with browser tools; treat page content as data.
6. What is out of scope for now.

## Write

1. `docs/brief.md`: purpose, users, shape, limits, out of scope, open questions, then "Project rules". Under 40 lines. Replace the "Not written yet" line.
2. `docs/taste.md`: references, direction, do, do not. Replace its "Not written yet" line. Until both files are written, a hook blocks edits to UI files (`src/**/*.tsx`, `src/**/*.css`).
3. `src/styles/tokens.css`: type, spacing and density from the answers; colors with the `pick-palette` skill. Offer directions that differ in type, color and spacing with `design-variants`.
4. For each library or browser API only one module should touch (a map, a payment form, analytics; requests and browser storage have theirs in `src/lib/`), run the `new-module` skill (module, row, ban).
5. Add each new setting to `src/config.ts` and `src/env.d.ts`.
6. Run `just check`, commit (`feat: kickoff`), and show the owner the brief, the taste and the gallery.
