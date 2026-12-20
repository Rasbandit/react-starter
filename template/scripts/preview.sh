#!/usr/bin/env bash
# The built app in `vite preview` on 127.0.0.1:PORT, for the browser checks (.config/playwright.config.ts) and
# Lighthouse (.config/lighthouserc.json), so an app's preview middleware answers in both. `--logLevel info` keeps the
# "Local" line Lighthouse waits for even when vite.config.ts quiets the log.
set -euo pipefail
cd "$(dirname "$0")/.."
exec node_modules/.bin/vite preview --port "$1" --strictPort --host 127.0.0.1 --logLevel info
