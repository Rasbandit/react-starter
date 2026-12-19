#!/usr/bin/env bash
# PostToolUse hook: format the file Claude just wrote, if it is this app's and oxfmt handles it.
set -euo pipefail
command -v jq >/dev/null || { echo "format-file: jq is not installed" >&2; exit 2; }
file=$(jq -r '.tool_input.file_path // empty')
app=$(cd "$(dirname "$0")/../.." && pwd)
case "$file" in
  "$app"/node_modules/*) exit 0 ;;
  "$app"/*.js | "$app"/*.jsx | "$app"/*.ts | "$app"/*.tsx | "$app"/*.json | "$app"/*.css | "$app"/*.html) ;;
  *) exit 0 ;;
esac
cd "$app"
node_modules/.bin/oxfmt --no-error-on-unmatched-pattern "$file" >&2 || exit 2
