#!/usr/bin/env bash
# Stop hook: type-check, and lint only the files changed on this branch (committed since the merge
# base with origin/main, staged, unstaged or untracked). A change to a shared config lints
# everything. Reads the hook JSON on stdin and uses the app folder this script lives in, so it
# works in a monorepo subfolder and in sibling worktrees.
set -euo pipefail
command -v jq >/dev/null || { echo "lint-changed: jq is not installed" >&2; exit 2; }
input=$(cat)
[[ $(jq -r '.stop_hook_active // false' <<<"$input") == true ]] && exit 0
cd "$(dirname "$0")/../.."
base=$(git merge-base HEAD origin/main 2>/dev/null || git rev-parse HEAD)
changed=$({
  git diff --name-only --relative "$base" -- .
  git ls-files --others --exclude-standard -- .
} | sort -u)
[[ -n $changed ]] || exit 0
if grep -qE '^(\.config/|\.oxlintrc\.json|oxlint-debt\.json|tsconfig\.json|package\.json)' <<<"$changed"; then
  set --
else
  mapfile -t files < <(grep -E '\.(js|jsx|ts|tsx|mjs|cjs)$' <<<"$changed" | while read -r f; do [[ -f $f ]] && echo "$f"; done)
  ((${#files[@]})) || exit 0
  set -- "${files[@]}"
fi
echo "lint-changed: oxlint ${*:-(all files)}" >&2
node_modules/.bin/tsc -p tsconfig.json >&2 || exit 2
node_modules/.bin/oxlint --type-aware --deny-warnings "$@" >&2 || exit 2
