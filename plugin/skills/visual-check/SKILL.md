---
name: visual-check
description: Look at changed pages in a real browser at phone and desktop width, including the loading sequence. Use after any visible change, before calling it done.
---

1. `just build`, then `node_modules/.bin/vite preview --port 4399` (http://127.0.0.1:4399).
2. With the chrome-devtools MCP (`.mcp.json`) or `bunx playwright` scripts, open each changed page and `/gallery.html`.
3. At 390 and 1280 px wide, in the light and the dark theme (emulate `prefers-color-scheme`), check: overflow, clipping, alignment, contrast, the focus ring on Tab, dialogs and popups open, trap focus and close with Escape, no console errors. In dark also look for what vanishes: shadows, borders, logos, images with a white ground. Once with forced colors on (emulate `forced-colors: active`): every state still shows.
4. Loading order: on a throttled connection (Chrome DevTools protocol `Network.emulateNetworkConditions`, about 1.6 Mbps and 150 ms latency) record the first seconds (`Page.startScreencast`). Look at the frames in order: nothing appears unstyled, text does not change font or move, nothing shifts (log `layout-shift` entries with a PerformanceObserver), late content has space reserved.
5. Compare with `docs/taste.md` and `docs/brief.md`. Report what you saw, with screenshots and what you did not check. Stop the server.
