#!/usr/bin/env bash
# PreToolUse hook: block edits to UI code (src/**/*.tsx, src/**/*.css) until docs/brief.md and
# docs/taste.md are written (skill: project-kickoff). Design work needs the brief first.
set -euo pipefail
command -v jq >/dev/null || { echo "require-brief: jq is not installed" >&2; exit 2; }
file=$(jq -r '.tool_input.file_path // empty')
app=$(cd "$(dirname "$0")/../.." && pwd)
case "$file" in
  "$app"/src/*.tsx | "$app"/src/*.css) ;;
  *) exit 0 ;;
esac
cd "$app"
for doc in docs/brief.md docs/taste.md; do
  if [[ ! -s $doc ]] || grep -q 'Not written yet' "$doc"; then
    echo "Blocked: write docs/brief.md and docs/taste.md first (skill: project-kickoff)." >&2
    exit 2
  fi
done
