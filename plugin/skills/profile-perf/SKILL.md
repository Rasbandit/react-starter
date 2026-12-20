---
name: profile-perf
description: Measure frame rate, long tasks, memory and bundle cost with a Chrome performance trace on desktop and on Android over adb, fix one thing and re-measure. Use for any screen that feels slow, gets slower, or after adding a heavy dependency.
---

## Setup
`just build && node_modules/.bin/vite preview --port 4399`. Android: `adb devices`, `adb reverse tcp:4399 tcp:4399`, `adb forward tcp:9222 localabstract:chrome_devtools_remote`, then attach the chrome-devtools MCP (`.mcp.json`) to port 9222.

## Measure (desktop, then Android)
Record a Chrome performance trace. Report:
- interaction to next paint for the main interactions, and long tasks over 50 ms (count, longest)
- fps (median and worst second) while anything animates
- JS heap at start and end; React renders per interaction (React DevTools profiler if needed)
- bundle: `just size`, and which chunk a new dependency landed in (`vite build` output)

## Degradation
- Use the screen for 5 minutes: heap and fps must hold.
- Open and close dialogs and navigate away and back 10 times: heap and listeners must not grow.
- Hide the tab: CPU should fall to idle.

## Fix
Change one thing, re-measure the same way, keep it only if the number moved. Report before and after, and what was not measured. Never raise a budget in `.size-limit.json` or `.config/lighthouserc.json` without the owner's yes.
