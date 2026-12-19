---
name: project-kickoff
description: Interview the owner about a new React app, then write its brief, first modules and shared-module rows. Use first on a freshly generated project.
---

## Interview

Ask with AskUserQuestion, 2 to 4 questions per round, each with suggested answers. Wait for the answers before the next round. Skip what is known; follow up on vague answers. The owner may not be a React expert: explain choices in plain words.

1. Purpose: what the app does, who uses it, what "working" looks like.
2. Shape: pages and routes, where it runs (beside a server, static host), what it talks to (an HTTP API, live updates, files).
3. Limits: browsers and devices, offline, accessibility needs, load-time budget.
4. Libraries the owner already wants or rules out (routing, data fetching, forms). The UI kit is not chosen here: it comes from the starter.
5. What is out of scope for now.

## Write

1. `docs/brief.md`: purpose, users, shape, limits, out of scope, open questions, then "Project rules". Under 40 lines. Replace the "Not written yet" line.
2. For each library or browser API only one module should touch (the HTTP client, storage, the router), run the `new-module` skill (module, row, ban).
3. Add each new setting to `src/config.ts` and `src/env.d.ts`.
4. Run `just check`, commit (`feat: kickoff`), and show the owner the brief.
