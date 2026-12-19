#!/usr/bin/env bash
# Renders the template into a temp dir and runs every gate there. Each gate is shown to accept
# the clean project and to reject a bad example. Needs network for `bun install` (cached after the
# first run). Each run's temp dir holds two installed apps (about 15k files); KEEP=1 keeps it.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
[[ -n ${KEEP:-} ]] || trap 'rm -rf "$tmp"' EXIT
out=$tmp/app
shellcheck "$here"/check.sh "$here"/template/scripts/*.sh "$here"/template/.claude/hooks/*.sh
actionlint "$here"/.github/workflows/*.yml
jq -e . "$here"/.claude-plugin/marketplace.json "$here"/plugin/.claude-plugin/plugin.json >/dev/null
die() { echo "FAIL: $*" >&2; exit 1; }
unpinned() { grep -HnE '^\s*(- )?uses:' "$@" | grep -vE 'uses: \./|@[0-9a-f]{40}( |$)'; }
git() { command git -c commit.gpgsign=false "$@"; }
render() { # render DEST [copier -d args]
  local dest=$1; shift
  uvx copier copy --quiet --defaults --vcs-ref=HEAD -d project_name=demo "$@" "$here" "$dest"
}

render "$out"
cd "$out"
git init -q -b main
bun install --silent
git add -A && LEFTHOOK=0 git commit -qm "feat: init"
commit() { git add -A && LEFTHOOK=0 git commit -q --allow-empty -m "$1"; } # fixtures skip the hooks under test
reset() { git reset -q --hard "$1" && git clean -fdq -e node_modules -e coverage; }
log=$tmp/log
rejects() { # rejects WHY CMD...: CMD must fail on the bad example, saying WHY (output in $log)
  local why=$1; shift
  if "$@" >"$log" 2>&1 || ! grep -q "$why" "$log"; then
    cat "$log"; echo "FAIL: $* did not reject the bad example with '$why'" >&2; exit 1
  fi
  echo "ok: $* rejects the bad example: $(grep -m1 "$why" "$log" | cut -c1-90)"
}
add() { printf '%s\n' "$1" >> "$2"; }
init=$(git rev-parse HEAD)
dupe=$'export function total(xs: number[]): number {\n  let t = 0;\n  for (const x of xs) {\n    t += x * 2 + 1;\n  }\n  if (t > 100) {\n    t -= 7;\n  }\n  let u = 3;\n  for (const x of xs) {\n    u = u * 31 + x;\n  }\n  return t + u;\n}'

echo "== workflows: every action and the shared workflow pinned to a commit SHA"
unpinned "$here"/.github/workflows/*.yml .github/workflows/*.yml && die "unpinned action"
printf '    steps:\n      - uses: oven-sh/setup-bun@v2\n' > "$log.yml"
unpinned "$log.yml" >/dev/null || die "the pin check accepted a tag"
echo "ok: all pinned; the check rejects a tag"
jq -e '.permissions.deny | index("Bash(LEFTHOOK=0 *)") and index("Bash(git -c core.hooksPath*)")' .claude/settings.json >/dev/null \
  || die "hook bypasses are not denied"

echo "== clean project passes every gate"
git update-ref refs/remotes/origin/main HEAD
just check
just secrets

echo "== 1 format"
add 'export const spaced   =  1' src/config.ts
rejects "Format issues" just fmt-check; reset "$init"

echo "== 2 strict TypeScript (noUncheckedIndexedAccess)"
add $'const names = ["a"];\nexport const first: string = names[0];' src/config.ts
rejects "TS2322" just typecheck; reset "$init"

echo "== 3 lint: type-aware rules, warnings as errors"
add $'async function load(): Promise<number> {\n  return await Promise.resolve(1);\n}\nexport function run(): void {\n  load();\n}' src/config.ts
rejects "no-floating-promises" just lint; reset "$init"
jq '.rules["eslint/no-plusplus"] = "warn"' .oxlintrc.json > x.json && mv x.json .oxlintrc.json
add $'export function next(n: number): number {\n  let m = n;\n  m++;\n  return m;\n}' src/config.ts
rejects "no-plusplus" just lint; reset "$init"

echo "== 4 shared-module ban (settings only in src/config.ts)"
add 'export const name = import.meta.env.VITE_APP_NAME;' src/App.tsx
rejects "restricted" just lint; reset "$init"

echo "== 5 tests"
sed -i 's/toBe("demo")/toBe("other")/' src/App.test.tsx
rejects "1 failed" just test; reset "$init"

echo "== 6 changed-line coverage"
add $'export function double(n: number): number {\n  return n * 2;\n}' src/math.ts
just test >/dev/null
rejects "uncovered changed lines" just coverage-changed
printf 'import { expect, test } from "vitest";\nimport { double } from "./math";\n\ntest("doubles", () => {\n  expect(double(2)).toBe(4);\n});\n' > src/math.test.ts
just test >/dev/null
just coverage-changed
echo "ok: the same change passes once a test runs it"
reset "$init"

echo "== 7 unused code and unused dependencies"
add 'export const unusedSetting = 1;' src/config.ts
rejects "Unused exports" just unused; reset "$init"
jq '.dependencies["is-odd"] = "^3.0.1"' package.json > x.json && mv x.json package.json
rejects "Unused dependencies" just unused; reset "$init"

echo "== 8 copy-paste detector"
mkdir -p src/dupes
add "$dupe" src/dupes/a.ts
add "$dupe" src/dupes/b.ts
git update-ref -d refs/remotes/origin/main
rejects "Clone found" just dup
commit "feat: existing copies"
git update-ref refs/remotes/origin/main HEAD
just dup >/dev/null
echo "ok: copies already on origin/main pass"
add "$dupe" src/dupes/c.ts
rejects "Clone found" just dup
reset "$init"; git update-ref refs/remotes/origin/main HEAD

echo "== 9 secret scanning on commit"
for f in .env.local .env.production.local; do git check-ignore -q "$f" || die "$f is not git-ignored"; done
git check-ignore -q .env && die ".env must stay committable (it holds public defaults)"
echo "ok: local env files are git-ignored"
echo 'clean = 1' > clean.txt
git add clean.txt
lefthook run pre-commit --no-auto-install >/dev/null
printf 'token = "ghp_%s"\n' "$(head -c 64 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 36)" > leak.txt
git add leak.txt
rejects "leaks found" lefthook run pre-commit --no-auto-install; reset "$init"

echo "== 10 commit messages"
commit "feat: add login"
scripts/commit-msg.sh --range "$init" HEAD
commit "Added login"
rejects "bad commit subject" scripts/commit-msg.sh --range "$init" HEAD
echo "feat: add login with a subject that runs past fifty chars" > "$tmp/msg"
rejects "bad commit subject" scripts/commit-msg.sh "$tmp/msg"
reset "$init"

echo "== 11 project configs cannot loosen the template's bases"
just config-check >/dev/null
jq '.compilerOptions.noUncheckedIndexedAccess = false' tsconfig.json > x.json && mv x.json tsconfig.json
rejects "noUncheckedIndexedAccess must stay true" just config-check; reset "$init"
jq '.compilerOptions.strictNullChecks = false' tsconfig.json > x.json && mv x.json tsconfig.json
rejects "strictNullChecks must stay true" just config-check; reset "$init"
jq '.rules["typescript/no-explicit-any"] = "off"' .oxlintrc.json > x.json && mv x.json .oxlintrc.json
rejects "no-explicit-any is denied" just config-check; reset "$init"
jq '.overrides += [{"files": ["src/**"], "rules": {"typescript/no-explicit-any": "off"}}]' .oxlintrc.json > x.json && mv x.json .oxlintrc.json
rejects "override turns off" just config-check; reset "$init"
jq '.overrides = [{"files": ["src/**"], "rules": {"eslint/no-console": "off"}}]' oxlint-debt.json > x.json && mv x.json oxlint-debt.json
rejects "exact files" just config-check; reset "$init"
jq '.extends = ["./.config/oxlint.base.json"]' .oxlintrc.json > x.json && mv x.json .oxlintrc.json
rejects '"extends" must be' just config-check; reset "$init"
jq '.rules["eslint/complexity"] = ["error", 500]' .oxlintrc.json > x.json && mv x.json .oxlintrc.json
rejects "complexity must keep the template base's options" just config-check; reset "$init"
jq '.ignorePatterns = ["src/**"]' .oxlintrc.json > x.json && mv x.json .oxlintrc.json
rejects "ignorePatterns hides files" just config-check; reset "$init"
echo 'src/' > .eslintignore
rejects ".eslintignore: lint config lives" just config-check; reset "$init"
echo '{"rules": {"eslint/no-console": "off"}}' > src/.oxlintrc.json
rejects "src/.oxlintrc.json: lint config lives" just config-check; reset "$init"
printf '/* oxlint-disable */\nexport function show(v: unknown): void {\n  console.log(v);\n}\n' > src/show.ts
just lint >/dev/null || die "fixture: oxlint did not honor the disable comment"
rejects "suppression comment" just config-check; reset "$init"
add $'// @ts-expect-error: wrong type\nexport const n: number = "x";' src/config.ts
rejects "suppression comment" just config-check; reset "$init"
# Without coverage.include an untested file is missing from the report, so changed-line coverage
# passes it (an adopted app's vite.config.ts usually has no include).
sed -i 's|coverage: { include: \["src/\*\*"\], exclude: \["src/main.tsx"\] },||' vite.config.ts
grep -q 'coverage:' vite.config.ts && die "fixture: vite.config.ts still sets coverage"
rejects 'coverage.include must list "src/\*\*"' just config-check; reset "$init"
sed -i 's|exclude: \["src/main.tsx"\]|exclude: ["src/main.tsx", "src/**/*.ts"]|' vite.config.ts
rejects "coverage.exclude lists exact files" just config-check; reset "$init"
echo 'export default {};' > vitest.config.ts
rejects "vitest.config.ts: lint config lives" just config-check; reset "$init"

echo "== 12 template tools stay in package.json"
jq 'del(.devDependencies.knip)' package.json > x.json && mv x.json package.json
rejects "run 'just deps'" just deps-check
just deps >/dev/null 2>&1
just deps-check
jq -e '.devDependencies.knip' package.json >/dev/null || die "just deps did not add knip back"
echo "ok: just deps adds the missing tool back"
reset "$init"; bun install --silent

echo "== 13 template-owned and project-owned files"
add '// mine' src/App.tsx
add '# mine' docs/shared-modules.md
add '# mine' project.just
jq '.rules["eslint/no-plusplus"] = "error"' .oxlintrc.json > x.json && mv x.json .oxlintrc.json
echo 'local edit' >> AGENTS.md
add '# local' justfile
commit "chore: local edits"
mine=$(git rev-parse HEAD)
uvx copier recopy --quiet --defaults --overwrite --vcs-ref=HEAD
git diff --exit-code "$mine" -- src docs project.just .oxlintrc.json package.json tsconfig.json
if grep -q 'local edit' AGENTS.md || grep -q '# local' justfile; then die "copier kept a local edit to a template-owned file"; fi
echo "ok: copier recopy keeps project-owned files and resets template-owned ones"
reset "$init"

echo "== 13b copier update never recreates a project-owned file the project deleted"
# copier update needs the template commit the project came from, so render from a committed copy.
starter=$tmp/starter
git -C "$here" ls-files -co --exclude-standard | while read -r f; do
  [[ -e $here/$f ]] && install -D "$here/$f" "$starter/$f"
done
(cd "$starter" && git init -q && git add -A && git commit -qm "feat: starter")
owned=$(sed -n '/^_skip_if_exists:/,/^$/s/^  - //p' "$here"/copier.yml)
excluded=$(sed -n "/^_exclude:/,/^_/s/^  - .*'update' %}\(.*\){% endif %}\"\$/\1/p" "$here"/copier.yml)
[[ $owned == "$excluded" ]] || die "copier.yml: _exclude on update must list exactly the _skip_if_exists paths"
upd=$tmp/upd
uvx copier copy --quiet --defaults -d project_name=demo "$starter" "$upd"
(
  cd "$upd" && git init -q -b main && git add -A && git commit -qm "feat: init"
  while read -r p; do git rm -rqf --ignore-unmatch -- "$p"; done <<<"$owned"
  git commit -qm "chore: drop project-owned files"
  uvx copier update --quiet --defaults 2>/dev/null
  back=$(git status --porcelain)
  [[ -z $back ]] || die "copier update recreated deleted project-owned files: $back"
)
echo "ok: after deleting every project-owned file, copier update leaves them deleted"

echo "== 14 debt mode"
just debt >/dev/null 2>&1
git diff --exit-code oxlint-debt.json
add $'export function show(v: unknown): void {\n  console.log(v);\n}' src/legacy.ts
add 'export const legacyName = 1;' src/legacy.ts
rejects "no-console" just lint
just debt
jq -e '.overrides[] | select(.rules["eslint/no-console"] == "off" and .files == ["src/legacy.ts"])' oxlint-debt.json >/dev/null \
  || { cat oxlint-debt.json; die "debt did not list no-console for src/legacy.ts"; }
just lint
just unused
just config-check
just fmt-check
echo "ok: debt mode lists the failing rule for that file and the unused export, then the gates pass"
add $'export function shout(v: unknown): void {\n  console.log(v);\n}' src/fresh.ts
rejects "no-console" just lint
echo "ok: a new file still gets the rule"
reset "$init"

echo "== 15 Stop hook lints only changed files, committed work included"
hook() { echo '{}' | .claude/hooks/lint-changed.sh; }
hook
add $'export function a(v: unknown): void {\n  console.log(v);\n}' src/old.ts
commit "feat: bad old file"
git update-ref refs/remotes/origin/main HEAD
add $'export function b(v: unknown): void {\n  console.log(v);\n}' src/new.ts
commit "feat: bad new file"
rejects "no-console" hook
grep -q 'old.ts' "$log" && { cat "$log"; die "hook linted an unchanged file"; }
reset HEAD~1
add '// a clean change' src/App.tsx
commit "feat: clean change"
hook
echo "ok: the hook passes when only clean files changed (old.ts, unchanged, is not linted)"
reset "$init"; git update-ref refs/remotes/origin/main HEAD

echo "== 16 format hook formats the file Claude wrote"
add 'export const spaced   =  1' src/config.ts
echo "{\"tool_input\": {\"file_path\": \"$out/src/config.ts\"}}" | .claude/hooks/format-file.sh
just fmt-check >/dev/null || die "the format hook left the file unformatted"
echo "ok: the format hook formatted src/config.ts"
reset "$init"

echo "== 17 monorepo: the app in a subfolder beside a server"
mono=$tmp/mono
mkdir -p "$mono" && cd "$mono" && git init -q -b main
printf '[package]\nname = "server"\n' > Cargo.toml
render "$mono/web" -d repo_subdir=web
[[ -e web/.github ]] && die "a subfolder app rendered its own .github (GitHub only reads the repo root's)"
(cd web && bun install --silent)
[[ -e lefthook.yml || -e .git/hooks/pre-commit ]] && die "installing the app's packages touched the repo root's git hooks"
echo "ok: bun install in web/ leaves the repo root's git hooks alone"
printf 'extends:\n  - web/lefthook.yml\n' > lefthook.yml
git add -A
git commit -qm "feat: init"
lefthook install >/dev/null
git update-ref refs/remotes/origin/main HEAD
(cd web && just check >/dev/null)
echo "ok: every gate passes inside web/"
add 'export const spaced   =  1' web/src/config.ts && git add -A
rejects "Format issues" git commit -m "feat: bad format"
git reset -q --hard
git add -A
rejects "bad commit subject" git commit --allow-empty -m "Added login"
printf 'token = "ghp_%s"\n' "$(head -c 64 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 36)" > web/leak.txt
git add -A
rejects "leaks found" git commit -m "feat: leak"
git reset -q --hard && git clean -fdq -e node_modules -e coverage
add $'export function double(n: number): number {\n  return n * 2;\n}' web/src/math.ts
(cd web && just test >/dev/null)
rejects "uncovered changed lines" bash -c 'cd web && just coverage-changed'
echo "ok: root hooks run the app's jobs; changed-line coverage reads paths inside web/"

echo "all gates proven${KEEP:+ (kept: $tmp)}"
