#!/usr/bin/env bash
# Changed-line coverage. Of the lines changed since the merge base with origin/main (committed,
# staged, unstaged or untracked) that the coverage report lists as executable, at least MIN percent
# must have run in a test. Paths are relative to this folder, so it works in a monorepo subfolder.
# Usage: coverage-changed.sh LCOV MIN
set -euo pipefail
cd "$(dirname "$0")/.."
lcov=$1 min=$2
[[ -s $lcov ]] || { echo "coverage-changed: $lcov is missing; run 'just test' first" >&2; exit 1; }
if ! base=$(git merge-base HEAD origin/main 2>/dev/null); then
  echo "coverage-changed: no origin/main to compare with; skipped" >&2
  exit 0
fi
changed=$(mktemp)
trap 'rm -f "$changed"' EXIT
{
  git diff -U0 --relative --no-color "$base" -- . | awk '
    /^\+\+\+ / { file = substr($0, 7); next }
    /^@@ / {
      split($3, r, ","); start = substr(r[1], 2); n = (2 in r) ? r[2] : 1
      for (i = 0; i < n; i++) print file ":" start + i
    }'
  git ls-files --others --exclude-standard -- . | while read -r f; do
    awk -v f="$f" '{ print f ":" NR }' "$f"
  done
} | sort -u > "$changed"
awk -v root="$PWD/" -v min="$min" '
  NR == FNR { changed[$0] = 1; next }
  /^SF:/ { file = substr($0, 4); sub("^" root, "", file); next }
  /^DA:/ {
    split(substr($0, 4), d, ",")
    key = file ":" d[1]
    if (!(key in changed)) next
    total++
    if (d[2] > 0) hit++; else missed = missed "\n  " key
  }
  END {
    if (total == 0) { print "coverage-changed: no changed executable lines"; exit 0 }
    pct = 100 * hit / total
    printf "coverage-changed: %d of %d changed lines covered (%.0f%%, minimum %d%%)\n", hit, total, pct, min
    if (pct < min) { print "uncovered changed lines:" missed > "/dev/stderr"; exit 1 }
  }' "$changed" "$lcov"
