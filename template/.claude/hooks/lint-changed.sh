#!/usr/bin/env bash
# Stop hook: type-check, lint (oxlint, stylelint) and ui-check the files changed on this branch
# (committed since the merge base with origin/main, staged, unstaged or untracked). A change to a shared config lints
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
existing() { while read -r f; do [[ -f $f ]] && echo "$f"; done; }
mapfile -t css < <(grep -E '\.css$' <<<"$changed" | existing)
if grep -qE '^(\.config/|\.oxlintrc\.json|oxlint-debt\.json|tsconfig\.json|package\.json)' <<<"$changed"; then
  code=(.)
else
  mapfile -t code < <(grep -E '\.(js|jsx|ts|tsx|mjs|cjs)$' <<<"$changed" | existing)
fi
((${#code[@]} + ${#css[@]})) || exit 0
if ((${#code[@]})); then
  echo "lint-changed: oxlint ${code[*]}" >&2
  node_modules/.bin/tsc -p tsconfig.json >&2 || exit 2
  [[ ${code[*]} == . ]] && code=()
  node_modules/.bin/oxlint --type-aware --deny-warnings "${code[@]}" >&2 || exit 2
fi
if ((${#css[@]})); then
  echo "lint-changed: stylelint ${css[*]}" >&2
  node_modules/.bin/stylelint --max-warnings 0 "${css[@]}" >&2 || exit 2
fi
scripts/ui-check.sh >&2 || exit 2
