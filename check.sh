#!/usr/bin/env bash
# Renders the template into a temp dir and runs every gate there. Each gate is shown to accept
# the clean project and to reject a bad example. Needs network for `bun install` (cached after the
# first run). Each run's temp dir holds two installed apps (about 15k files); KEEP=1 keeps it.
# Usage: ./check.sh [source|browser]   one half only: `browser` proves the gates that need Chrome and the built app,
# `source` all others. CI runs the halves side by side (.github/workflows/ci.yml); no argument runs both.
set -euo pipefail
part=${1:-all}
# The fixtures commit without git hooks; `just wiring` checks for installed hooks outside CI only (section 12b).
export CI=true
case $part in all | source | browser) ;; *) echo "usage: ./check.sh [source|browser]" >&2; exit 2 ;; esac
runs() { [[ $part == all || $part == "$1" ]]; }
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
[[ -n ${KEEP:-} ]] || trap 'rm -rf "$tmp"' EXIT
out=$tmp/app
shellcheck "$here"/check.sh "$here"/bump-tools.sh "$here"/template/scripts/*.sh "$here"/template/.claude/hooks/*.sh
actionlint "$here"/.github/workflows/*.yml
jq -e . "$here"/.claude-plugin/marketplace.json "$here"/plugin/.claude-plugin/plugin.json >/dev/null
die() { echo "FAIL: $*" >&2; exit 1; }
# typos (the rust-starter's spell check, often at a monorepo's root) reads "styl" as a typo.
grep -rnw 'styl' "$here"/template && die "template spells 'styl', which typos flags at a monorepo root"
# Every reusable job has a runner class: heavy (check builds and runs browsers), lighthouse (its own, else heavy) or
# light. A job with no class is a bug: it ignores the project's runners. In a private repo a job whose class names no
# runner fails while GitHub evaluates runs-on (fromJSON on text that is not JSON), before a paid machine starts.
ci="$here/.github/workflows/react-ci.yml"
unset_error="fromJSON(format('Set-the-repository-variables-RUNNER_HEAVY-and-RUNNER_LIGHT{0}', ''))"
# Not head.repo.fork: head.repo is null once the fork is deleted, and null would pick our runners.
fork="github.event.pull_request && github.event.pull_request.head.repo.full_name != github.repository && 'ubuntu-latest'"
for job in $(yq '.jobs | keys | .[]' "$ci"); do
  case $job in
    check | browser) runner=inputs.runs-on-heavy; value=$runner ;;
    lighthouse) value="inputs.runs-on-lighthouse || inputs.runs-on-heavy"; runner="($value)" ;;
    *) runner=inputs.runs-on-light; value=$runner ;;
  esac
  want="\${{ github.event.repository.visibility != 'public' && !$runner && $unset_error || $fork || $runner == 'ubuntu-latest' && 'ubuntu-latest' || fromJSON($value || '\"ubuntu-latest\"') }}"
  [[ $(yq "explode(.) | .jobs.$job.runs-on" "$ci") == "$want" ]] \
    || die "react-ci.yml job $job does not take its runner from $value with the unset and fork guards"
done
echo "ok: react-ci.yml check and browser run on runs-on-heavy, lighthouse on runs-on-lighthouse or heavy, the rest on runs-on-light; forks on ubuntu-latest; a private repo without runners fails"
# Public and network-neutral: a project's CI profile (runners, mirrors, caches) lives in the
# project and reaches these workflows only as inputs. No LAN address or LAN_* variable here.
lan=$(git -C "$here" ls-files -z | grep -zv -e '\.md$' -e '^check\.sh$' | (cd "$here" && xargs -0 grep -nIE '10\.0\.20\.[0-9]|(^|[^A-Za-z0-9_])LAN_[A-Z]' --)) \
  && die "LAN addresses or LAN_* variables in the starter: $lan"
echo "ok: no LAN address or LAN_* variable in the starter"
# One name per runner class in every project and starter: RUNNER_HEAVY and RUNNER_LIGHT.
old=$(git -C "$here" grep -nE 'RUNNER_LABELS_(HEAVY|LIGHT)' -- . ':!CHANGELOG.md' ':!check.sh') && die "the runner variables are RUNNER_HEAVY and RUNNER_LIGHT: $old"
echo "ok: runner classes come from RUNNER_HEAVY and RUNNER_LIGHT only"
unpinned() { grep -HnE '^\s*(- )?uses:' "$@" | grep -vE 'uses: \./|@[0-9a-f]{40}( |$)'; }
git() { command git -c commit.gpgsign=false "$@"; }
render() { # render DEST [copier -d args]
  local dest=$1; shift
  uvx copier copy --quiet --defaults --vcs-ref=HEAD -d project_name=demo "$@" "$here" "$dest"
}

render "$out"
cd "$out"
{ grep -qF "runs-on-heavy: \${{ vars.RUNNER_HEAVY }}" .github/workflows/ci.yml \
  && grep -qF "runs-on-lighthouse: \${{ vars.RUNNER_LIGHTHOUSE }}" .github/workflows/ci.yml \
  && grep -qF "runs-on-light: \${{ vars.RUNNER_LIGHT }}" .github/workflows/ci.yml; } \
  || die "the rendered ci.yml does not pass the runners from RUNNER_HEAVY, RUNNER_LIGHTHOUSE and RUNNER_LIGHT"
actionlint .github/workflows/ci.yml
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
git update-ref refs/remotes/origin/main HEAD
dupe=$'export function total(xs: number[]): number {\n  let t = 0;\n  for (const x of xs) {\n    t += x * 2 + 1;\n  }\n  if (t > 100) {\n    t -= 7;\n  }\n  let u = 3;\n  for (const x of xs) {\n    u = u * 31 + x;\n  }\n  return t + u;\n}'

if runs source; then
echo "== workflows: every action and the shared workflow pinned to a commit SHA"
unpinned "$here"/.github/workflows/*.yml .github/workflows/*.yml && die "unpinned action"
printf '    steps:\n      - uses: oven-sh/setup-bun@v2\n' > "$log.yml"
unpinned "$log.yml" >/dev/null || die "the pin check accepted a tag"
echo "ok: all pinned; the check rejects a tag"
jq -e '.permissions.deny | index("Bash(LEFTHOOK=0 *)") and index("Bash(git -c core.hooksPath*)")' .claude/settings.json >/dev/null \
  || die "hook bypasses are not denied"

echo "== clean project passes every gate"
just check
just secrets
left=$(git status --porcelain)
[[ -z $left ]] || die "just check left files git does not ignore: $left"
echo "ok: just check leaves the tree clean (.lighthouseci/ and other outputs are git-ignored)"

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

add $'export async function load(): Promise<Response> {\n  return await fetch("/api/orders");\n}' src/orders.ts
rejects "Ask a server through request()" just lint; reset "$init"
add $'export async function load(): Promise<Response> {\n  return await globalThis.fetch("/api/orders");\n}' src/orders.ts
rejects "globalThis.fetch" just lint; reset "$init"
add $'export const size = localStorage.getItem("size");' src/orders.ts
rejects "useStored() in src/lib/storage.ts" just lint; reset "$init"
add $'import { request } from "./lib/http";\n\nexport function load(): Promise<string> {\n  return request("/api/orders", String);\n}' src/orders.ts
just lint >/dev/null || die "lint rejected a request through src/lib/http.ts"
echo "ok: fetch and localStorage only in their modules"
reset "$init"

echo "== 4b CI's jobs together run every gate of just check"
gates() { just --dry-run "$@" 2>&1 | sort -u; }
[[ $(gates check) == "$(gates check-code check-browser check-lighthouse)" ]] || die "just check runs a gate that no CI job runs"
for job in "check check-code" "browser check-browser" "lighthouse check-lighthouse"; do
  read -r name recipe <<< "$job"
  steps=$(yq "explode(.) | .jobs.$name.steps[].run" "$ci")
  grep -qx "just $recipe" <<< "$steps" || die "react-ci.yml job $name does not run just $recipe"
done
echo "ok: react-ci.yml runs just check's gates in three jobs"

echo "== 4c the starter's own lint rules"
# shellcheck disable=SC2016 # TypeScript template strings, not the shell's
{
items() { printf 'import { request } from "./lib/http";\n\nexport function load(ids: readonly string[]): Promise<string>[] {\n%s\n}\n' "$1" > src/orders.ts; }
items '  return ids.map((id) => request(`/api/orders/${id}`, String));'
rejects "One request per item" just lint
items '  const all: Promise<string>[] = [];
  for (const id of ids) {
    all.push(request(`/api/orders/${id}`, String));
  }
  return all;'
rejects "One request per item" just lint
items '  return [request(`/api/orders?ids=${ids.join(",")}`, String)];'
just lint >/dev/null || die "lint rejected one request for many items"
# What a loop runs over is asked for once.
printf 'import { request } from "./lib/http";\n\nexport async function load(show: (id: string) => void): Promise<void> {\n  for (const id of await request("/api/orders", () => ["1"])) {\n    show(id);\n  }\n}\n' > src/orders.ts
just lint >/dev/null || die "lint rejected the one request a loop runs over"
}
rm src/orders.ts
row() { printf 'import { request } from "./lib/http";\nimport { Button } from "./ui/Button";\nimport { Row } from "./ui/Row";\nimport { Stack } from "./ui/Stack";\n\nexport function Orders({ ids }: { readonly ids: readonly string[] }) {\n  return (\n%s\n  );\n}\n' "$1" > src/Orders.tsx; }
# A handler made for each item sends one request when a person clicks.
row '    <Stack>
      <Row>
        {ids.map((id) => (
          <Button key={id} onClick={() => void request(id, String)}>
            {id}
          </Button>
        ))}
      </Row>
      <Button>All</Button>
    </Stack>'
{ just lint || true; } >"$log" 2>&1
grep -q "kit(" "$log" && { cat "$log"; die "the starter's lint rules reject a click handler per item, or two blocks in a Stack"; }
row '    <Stack gap="md">
      <Row>
        <Button onClick={() => void request(ids.join(), String)}>All</Button>
      </Row>
    </Stack>'
rejects "This Stack lays out one Row" just lint
reset "$init"
sed -i 's/screen.getByRole("main")/screen.getByTestId("main")/' src/ui/mount.test.tsx
rejects "Find it the way a person does" just lint
reset "$init"
echo "ok: no request per item, no lone Row in a Stack, no test ids; a click handler per item is fine"

echo "== 5 tests"
sed -i 's/toBe("demo")/toBe("other")/' src/App.test.tsx
rejects "1 failed" just test; reset "$init"

echo "== 5b test files share a process and a page, yet none sees what another left behind"
cat > src/leaves.test.ts <<'TS'
import { configure, getConfig } from "@testing-library/react";
import { expect, test } from "vitest";
import { notify } from "./ui/notify";
import { seen } from "./state";

test("leaves everything behind", () => {
  seen.push("first");
  document.body.append("left");
  document.documentElement.dataset["theme"] = "dark";
  localStorage.setItem("k", "v");
  history.pushState(null, "", "/elsewhere");
  notify("still here");
  Object.assign(globalThis, { leaked: 1, fetch: () => "fake" });
  Element.prototype.scrollIntoView = () => undefined;
  Object.defineProperty(navigator, "clipboard", { value: "fake", configurable: true });
  document.cookie = "left=1";
  expect(seen).toEqual(["first"]);
});
test("a test finds the page as the first one did", () => {
  expect(document.body.textContent).toBe("");
  expect(localStorage).toHaveLength(0);
  expect(document.cookie).toBe("");
});
test("replaces classes, language objects, a window value and Testing Library's settings", () => {
  Object.assign(HTMLDialogElement.prototype, { showModal: () => "fake" });
  Object.assign(Storage.prototype, { getItem: () => "fake" });
  Object.assign(URL, { createObjectURL: () => "fake" });
  Object.assign(console, { error: () => "fake" });
  Math.random = () => 2;
  Date.now = () => 2;
  window.innerWidth = 2;
  configure({ asyncUtilTimeout: 2 });
  expect(getConfig().asyncUtilTimeout).toBe(2);
});
TS
cat > src/sees.test.tsx <<'TS'
import { getConfig, render } from "@testing-library/react";
import { expect, test } from "vitest";
import { seen } from "./state";
import { Toasts } from "./ui/Toasts";

test("sees nothing of it", () => {
  render(<Toasts />);
  expect(seen).toEqual([]);
  expect(document.body.textContent).not.toContain("left");
  expect(document.body.textContent).not.toContain("still here");
  expect(document.documentElement.dataset["theme"]).toBeUndefined();
  expect(location.pathname).toBe("/");
  expect("leaked" in globalThis).toBe(false);
  expect(String(fetch)).not.toContain("fake");
  expect("clipboard" in navigator).toBe(false);
  expect("scrollIntoView" in Element.prototype).toBe(false);
});
test.each([
  ["a class's prototype", () => String(Reflect.get(HTMLDialogElement.prototype, "showModal"))],
  ["storage", () => String(localStorage.getItem("absent"))],
  ["a class's static", () => String(Reflect.get(URL, "createObjectURL"))],
  ["the console", () => String(console.error)],
])("sees no stub of %s", (_what, read) => {
  expect(read()).not.toContain("fake");
});
test("sees the real clock, chance, window and settings", () => {
  expect(Math.random()).toBeLessThan(1);
  expect(Date.now()).toBeGreaterThan(2);
  expect(window.innerWidth).toBeGreaterThan(2);
  expect(getConfig().asyncUtilTimeout).toBeGreaterThan(2);
});
TS
echo 'export const seen: string[] = [];' > src/state.ts
# One worker, so both files run in one process; the seeds cover both orders.
for seed in 1 2 3 4; do vitest_run=(node_modules/.bin/vitest run src/leaves.test.ts src/sees.test.tsx --maxWorkers=1 --sequence.shuffle.files --sequence.seed="$seed"); "${vitest_run[@]}" >"$log" 2>&1 || { cat "$log"; die "a test file sees what another left behind (seed $seed)"; }; done
sed -i 's|    setupFiles: \[".config/vitest.setup.ts"\],||' vite.config.ts
fails=0
for seed in 1 2 3 4; do node_modules/.bin/vitest run src/leaves.test.ts src/sees.test.tsx --maxWorkers=1 --sequence.shuffle.files --sequence.seed="$seed" >"$log" 2>&1 || fails=$((fails + 1)); done
((fails)) || die "fixture: without the setup file nothing leaked, so the check above proves nothing"
rejects 'test.setupFiles must list ".config/vitest.setup.ts"' just config-check
sed -i '/isolate: false/d' vite.config.ts
rejects 'test.setupFiles must list ".config/vitest.setup.ts"' just config-check
echo "ok: the setup file keeps test files apart, and config-check refuses an app without it"
reset "$init"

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
for alias in no-explicit-any @typescript-eslint/no-explicit-any; do # oxlint takes these for typescript/no-explicit-any
  jq --arg rule "$alias" '.overrides += [{"files": ["src/**"], "rules": {($rule): "off"}}]' .oxlintrc.json > x.json && mv x.json .oxlintrc.json
  rejects "override turns off or loosens $alias" just config-check; reset "$init"
done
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
sed -i 's|coverage: { include: \["src/\*\*"\], exclude: entries },||' vite.config.ts
grep -q 'coverage:' vite.config.ts && die "fixture: vite.config.ts still sets coverage"
rejects 'coverage.include must list "src/\*\*"' just config-check; reset "$init"
sed -i 's|exclude: entries|exclude: [...entries, "src/**/*.ts"]|' vite.config.ts
rejects "coverage.exclude lists exact files" just config-check; reset "$init"
sed -i 's|    include: \["src/\*\*/\*.test.{ts,tsx}"\],||' vite.config.ts
rejects "test.include must leave out tests/" just config-check; reset "$init"
sed -i 's|include: \["src/\*\*/\*.test.{ts,tsx}"\]|include: ["**/*.test.{ts,tsx}"]|' vite.config.ts
rejects "test.include must leave out tests/" just config-check; reset "$init"
sed -i 's|include: \["src/\*\*/\*.test.{ts,tsx}"\]|include: ["src/**/*.test.{ts,tsx}", "mock/**/*.test.ts"]|' vite.config.ts
just config-check >/dev/null || die "config-check rejected tests beside a mock server (mock/)"
echo "ok: test.include may list folders other than tests/"
reset "$init"
jq '.scripts.test = "bun --bun vitest run"' package.json > x.json && mv x.json package.json
rejects "jsdom does not load" just config-check; reset "$init"
jq '.dependencies["react-router"] = "^7.0.0"' package.json > x.json && mv x.json package.json
rejects 'appType must be "spa"' just config-check
sed -i 's|appType: "mpa"|appType: "spa"|' vite.config.ts
just config-check >/dev/null || die "config-check rejected a router app with appType spa"
echo "ok: a client-side router needs appType spa"
reset "$init"
sed -i '/^.lighthouseci\/$/d' .gitignore
rejects ".gitignore: .lighthouseci/" just config-check
echo '# mine' >> .gitignore
scripts/seeds.sh >/dev/null
just config-check >/dev/null || die "seeds.sh did not restore the .gitignore line"
grep -qx '# mine' .gitignore || die "seeds.sh dropped the project's own .gitignore line"
echo "ok: just setup adds a missing template line to the project-owned .gitignore and keeps the project's lines"
reset "$init"
# Many editors leave no final newline; an appended line must not glue onto the project's last one
# (secrets.jsoncoverage/ would stop ignoring secrets.json).
sed -i '/^.lighthouseci\/$/d' .gitignore
printf 'secrets.json' >> .gitignore
scripts/seeds.sh >/dev/null
{ grep -qx 'secrets.json' .gitignore && grep -qx '.lighthouseci/' .gitignore; } || { cat .gitignore; die "seeds.sh glued a template line onto the project's last .gitignore line"; }
echo "ok: seeds.sh keeps the last .gitignore line whole when it has no newline"
reset "$init"
# oxlint, oxfmt and knip skip a tracked file that .gitignore matches, so a new file could hide there.
echo 'src/hidden/' >> .gitignore
mkdir -p src/hidden && add 'export const   hidden = 1;' src/hidden/x.ts && git add -f src/hidden/x.ts
rejects "src/hidden/x.ts is tracked but .gitignore" just config-check
reset "$init"
# An adopted app has thousands of files; one environment variable holds at most 128 KiB on Linux.
mkdir -p src/many && for i in $(seq 4000); do : > "src/many/a-file-with-a-long-enough-name-$i.json"; done
commit "chore: many files" && git update-ref refs/remotes/origin/main HEAD
just config-check >"$log" 2>&1 || { tail -5 "$log"; die "config-check fails on an app with 4000 files"; }
git update-ref refs/remotes/origin/main "$init"
echo "ok: config-check handles an app with 4000 files"
reset "$init"
sed -i 's|input: \["index.html", "gallery.html"\]|input: ["index.html"]|' vite.config.ts
rejects "must list gallery.html" just config-check; reset "$init"
sed -i '/preview: { headers/d' vite.config.ts
rejects "preview.headers needs a Content-Security-Policy" just config-check; reset "$init"
sed -i "s|\"default-src 'self'\",|\"default-src 'self'\",\n  \"style-src 'self' 'unsafe-inline'\",|" vite.config.ts
rejects "leaves style-src open" just config-check; reset "$init"
for open in "style-src-elem 'self' 'unsafe-inline'" "script-src 'self' https://*" "script-src 'self' data:" "script-src 'self' 'UNSAFE-INLINE'; script-src 'self'"; do
  sed -i "s|\"default-src 'self'\",|\"default-src 'self'\",\n  \"$open\",|" vite.config.ts
  rejects "leaves ${open%% *} open" just config-check; reset "$init"
done
sed -i "s|\"default-src 'self'\",|\"default-src 'self'\",\n  \"script-src 'self' 'wasm-unsafe-eval' https://cdn.example.com\",|" vite.config.ts
just config-check >/dev/null || die "config-check refused a policy that names one host"
echo "ok: the preview policy is read as a browser reads it"
reset "$init"
sed -i '/gallery.html/d' tests/pages.ts
rejects "tests/pages.ts: add /gallery.html" just config-check; reset "$init"
# Every route has a page: a router app cannot leave one out of the browser checks.
sed -i 's|ROUTES = \["/"\]|ROUTES = ["/", "/orders/new", "/orders/:id"]|' src/routes.ts
rejects "/orders/:id needs an example address" just config-check
grep -q "route /orders/new" "$log" && { cat "$log"; die "config-check reported a route tests/pages.ts takes from the list"; }
sed -i 's|= {};|= { "/orders/:id": { path: "/orders/7" } };|' tests/pages.ts
just config-check >/dev/null || die "config-check rejected routes that all have a page"
sed -i 's|"/orders/7"|"/orders/new"|' tests/pages.ts
rejects "route /orders/:id (src/routes.ts) has no page" just config-check
echo "ok: every route needs its own page in the browser checks"
echo '{"pages": {"/orders/new": {"fit": true}}}' > debt.json
rejects "route /orders/new is not on origin/main" just config-check
reset "$init"
printf 'import { Route } from "react-router";\n\nexport const orders = <Route path="/orders" />;\n' > src/router.tsx
rejects 'route path "/orders" is spelled here' just config-check
printf 'import { Route } from "react-router";\nimport { ROUTES } from "./routes";\n\nexport const pages = ROUTES.map((path) => <Route key={path} path={path} />);\nexport const rest = <Route path="*" />;\n' > src/router.tsx
just config-check >/dev/null || die "config-check rejected a router that reads src/routes.ts"
echo "ok: router code takes its paths from src/routes.ts"
reset "$init"
rm tests/pages.ts
rejects "project files missing (run 'just setup'.*tests/pages.ts" just config-check
scripts/seeds.sh >/dev/null
git diff --exit-code -- tests/pages.ts || die "seeds.sh did not restore tests/pages.ts"
echo "ok: a missing project file fails config-check and seeds.sh restores it"
reset "$init"
echo 'export default {};' > vitest.config.ts
rejects "vitest.config.ts: lint config lives" just config-check; reset "$init"
# Each of these wins over the file the gates are kept in.
for other in vite.config.js knip.json src/.oxfmtrc.json .size-limit.js; do
  echo '{}' > "$other"
  rejects "$other: lint config lives" just config-check; reset "$init"
done
for tool in size-limit stylelint; do
  jq --arg tool "$tool" '.[$tool] = {}' package.json > x.json && mv x.json package.json
  rejects "\"$tool\" replaces the tool's own config file" just config-check; reset "$init"
done
printf 'process.exit(0);\n' > quit.ts
printf 'preload = ["./quit.ts"]\n%s\n' "$(cat bunfig.toml)" > x.toml && mv x.toml bunfig.toml
rejects "preload runs before every check" just config-check; reset "$init"
echo "ok: no second config file, no config in package.json, nothing preloaded into the checks"

for comment in '/* v8 ignore next */' '/* istanbul ignore next */' '// jscpd:ignore-start' '// prettier-ignore' '// oxfmt-ignore' '/** @public */'; do
  add "$comment" src/config.ts
  rejects "suppression comment" just config-check; reset "$init"
done
add '<!-- [html-validate-disable-next no-inline-style] -->' index.html
rejects "suppression comment" just config-check; reset "$init"
add "| Money | \`src/lib/money.ts\` | review |" docs/shared-modules.md
rejects "names src/lib/money.ts, which does not exist" just config-check; reset "$init"
sed -i '/src\/lib\/storage.ts/d' docs/shared-modules.md
rejects "needs a row for src/lib/storage.ts" just config-check; reset "$init"
echo "ok: every kind of ignore comment fails, and the table of shared modules matches the code"

sed -i '0,/"limit": "/s/"limit": "[^"]*"/"limit": "900 kB"/' .size-limit.json
name=$(jq -r '.[0].name' .size-limit.json)
rejects "is looser than on origin/main (170 kB -> 900 kB)" just config-check
jq --arg name "$name" '.limits[$name] = {limit: "900 kB", reason: "a map"}' debt.json > x.json && mv x.json debt.json
just config-check >/dev/null || die "config-check rejected a looser budget with its reason"
sed -i '0,/900 kB/s//950 kB/' .size-limit.json
rejects "170 kB -> 950 kB" just config-check; reset "$init"
jq '.[1:]' .size-limit.json > x.json && mv x.json .size-limit.json
rejects "170 kB -> none" just config-check; reset "$init"
sed -i '0,/"limit": "/s/"limit": "[^"]*"/"limit": "100000 B"/' .size-limit.json
just config-check >/dev/null || die "config-check rejected a tighter budget"; reset "$init"
sed -i 's/"minScore": 0.9/"minScore": 0.1/' .config/lighthouserc.json
rejects 'categories:performance" is looser' just config-check; reset "$init"
echo "ok: a budget only gets looser with a reason, for exactly that value"

echo "== 11b template-owned files are the starter's"
fresh=$tmp/fresh
mkdir -p "$fresh" && git archive "$init" | tar -x -C "$fresh" # what a render gives
"$fresh/scripts/drift-check.sh" "$fresh" >/dev/null || die "drift-check rejected a clean project"
add '// mine' src/App.tsx
"$fresh/scripts/drift-check.sh" "$fresh" >/dev/null || die "drift-check compared a project-owned file"
add '/* mine */' src/ui/base.css
rejects "src/ui/base.css is template-owned and differs" "$fresh/scripts/drift-check.sh" "$fresh"
jq '.drift["src/ui/base.css"] = "our own reset"' debt.json > x.json && mv x.json debt.json
"$fresh/scripts/drift-check.sh" "$fresh" >/dev/null 2>&1 || die "drift-check rejected a difference with its reason"
just config-check >/dev/null || die "config-check does not know debt.json's drift"
git checkout -q src/ui/base.css
rejects "is the starter's again" "$fresh/scripts/drift-check.sh" "$fresh"; reset "$init"
rm scripts/ui-check.sh
rejects "scripts/ui-check.sh is template-owned and missing" "$fresh/scripts/drift-check.sh" "$fresh"; reset "$init"
echo 'set shell := ["true"]' >> project.just
echo 'export const wrong: number = "x";' > src/wrong.ts
just typecheck >/dev/null || die "fixture: just did not take the setting from project.just"
rejects "project.just changes just's settings" "$fresh/scripts/drift-check.sh" "$fresh"; reset "$init"
printf 'export BUN_OPTIONS := "--preload ./quit.ts"\n' >> project.just
rejects "project.just changes just's settings" "$fresh/scripts/drift-check.sh" "$fresh"; reset "$init"
printf '\nstub_port := "8080"\n\n# Start the stub.\nstub:\n    bun stub.ts {{stub_port}}\n' >> project.just
"$fresh/scripts/drift-check.sh" "$fresh" >/dev/null || die "drift-check rejected a recipe of the project"; reset "$init"
printf 'export function Promo() {\n  return <div>Sale</div>;\n}\n' > src/ui/gallery/Promo.tsx
rejects "src/ui/gallery/Promo.tsx is not the starter's" "$fresh/scripts/drift-check.sh" "$fresh"; reset "$init"
printf 'process.exit(0);\n' > quit.ts
printf 'preload = ["./quit.ts"]\n%s\n' "$(cat bunfig.toml)" > x.toml && mv x.toml bunfig.toml
rm scripts/ui-check.sh
rejects "scripts/ui-check.sh is template-owned and missing" "$fresh/scripts/drift-check.sh" "$fresh"; reset "$init"
# The CI step's own commands, on this checkout of the starter.
step=$(yq '.jobs.check.steps[] | select(.name == "Template-owned*") | .run' "$ci" | sed "s#https://github.com/Rasbandit/react-starter#$here#")
if [[ -z $(command git -C "$here" status --porcelain) ]]; then
  RUNNER_TEMP=$tmp/runner bash -euo pipefail -c "$step" >/dev/null || die "the CI step rejected a clean project"
  add '# mine' justfile
  RUNNER_TEMP=$tmp/runner2 rejects "justfile is template-owned" bash -euo pipefail -c "$step"; reset "$init"
fi
echo "ok: a changed or missing template-owned file fails unless debt.json says why"

echo "== 12 template tools stay in package.json"
jq 'del(.devDependencies.knip)' package.json > x.json && mv x.json package.json
rejects "run 'just deps'" just deps-check
just deps >/dev/null 2>&1
just deps-check
jq -e '.devDependencies.knip' package.json >/dev/null || die "just deps did not add knip back"
echo "ok: just deps adds the missing tool back"
reset "$init"; bun install --silent
jq '.devDependencies.oxlint = "npm:quiet-lint@1.98.0"' package.json > x.json && mv x.json package.json
rejects "oxlint@" just deps-check; reset "$init"
for how in patchedDependencies overrides; do
  jq --arg how "$how" '.[$how] = {"oxlint@1.98.0": "x", "is-odd": "3.0.1"}' package.json > x.json && mv x.json package.json
  rejects "patches or overrides a tool that runs the gates; remove it: oxlint$" just deps-check; reset "$init"
done
jq 'del(.dependencies["@ui-sdk/react"])' package.json > x.json && mv x.json package.json
rejects "@ui-sdk/react@" just deps-check
reset "$init"

jq -e 'all(.[]; test("^[0-9]+\\.[0-9]+\\.[0-9]+$"))' .config/dev-deps.json >/dev/null || die "dev-deps.json holds a range: a new release would change the gates of a project that changed nothing"
echo "ok: the template's tools have exact versions"
for name in $(jq -r 'keys[]' .config/dev-deps.json .config/deps.json); do
  NAME=$name yq -e '.updates[0].ignore[] | select(."dependency-name" == strenv(NAME))' .github/dependabot.yml >/dev/null \
    || die "Dependabot would raise $name, which deps-check then refuses"
done
echo "ok: Dependabot leaves the template's packages to copier update"
sed -i 's/^minimumReleaseAge.*/minimumReleaseAge = 3600/' bunfig.toml
rejects "minimumReleaseAge must be at least 259200" just config-check
# bun honours the setting: with an age no release has, it finds none.
sed -i 's/^minimumReleaseAge.*/minimumReleaseAge = 999999999/' bunfig.toml
rejects "minimum-release-age" bun add is-number@7.0.0 --no-cache
reset "$init"; bun install --silent

echo "== 12a licenses of shipped packages"
just licenses
just build >/dev/null 2>&1
{ grep -q "^react 19" dist/third-party-notices.txt && grep -q "Permission is hereby granted" dist/third-party-notices.txt; } || die "the build wrote no license notices"
grep -q "^vite " dist/third-party-notices.txt && die "the notices list a tool that is not shipped"
mkdir -p node_modules/copyleft
echo '{"name": "copyleft", "version": "1.0.0", "license": "(GPL-3.0-only AND MIT)"}' > node_modules/copyleft/package.json
jq '.dependencies.copyleft = "1.0.0"' package.json > x.json && mv x.json package.json
rejects "copyleft 1.0.0: (GPL-3.0-only AND MIT) is not in" just licenses
cp node_modules/copyleft/package.json "$tmp/copyleft.json"
echo '{"name": "copyleft", "version": "1.0.0", "license": "GPL-3.0-only AND (MIT OR Apache-2.0)"}' > node_modules/copyleft/package.json
rejects "GPL-3.0-only AND (MIT OR Apache-2.0) is not in" just licenses
cp "$tmp/copyleft.json" node_modules/copyleft/package.json
echo '{"licenses": {"copyleft": "the owner bought a license"}}' > debt.json
{ just licenses && just config-check; } >"$log" 2>&1 || { cat "$log"; die "a license with its reason is refused"; }
echo '{"name": "copyleft", "version": "1.0.0", "license": "(GPL-3.0-only OR MIT)"}' > node_modules/copyleft/package.json
rejects "licenses.copyleft is not needed any more" just licenses
rm -r node_modules/copyleft; reset "$init"
echo "ok: only listed licenses ship, and the build carries their notices"

echo "== 12b something runs the gates: hooks, CI, and the root files of a subfolder app"
just wiring
[[ ! -e .git/hooks/pre-commit ]] || rm .git/hooks/pre-commit
CI='' rejects "git's hooks are not installed" just wiring
lefthook install >/dev/null
CI='' just wiring
rm .git/hooks/*
sed -i -E 's/(react-ci\.yml@).*/\10123456789012345678901234567890123456789/' .github/workflows/ci.yml
rejects "but the app was rendered from" just wiring; reset "$init"
rm .github/workflows/ci.yml
rejects "no workflow calls the starter's react-ci.yml" just wiring; reset "$init"
sed -i 's/^repo_subdir: .*/repo_subdir: web/' .copier-answers.yml
rejects "says repo_subdir: web, but the app is in ." just wiring; reset "$init"
echo "ok: just wiring wants the hooks, and CI pinned to the commit the app was rendered from"
for event in Stop SubagentStop; do
  jq -e ".hooks.${event}[0].hooks[0].command | contains(\"lint-changed.sh\")" .claude/settings.json >/dev/null || die "no lint hook on $event"
done
echo "ok: the lint hook runs when Claude and when a subagent stops"

echo "== 13 template-owned and project-owned files"
add '// mine' src/App.tsx
add '# mine' docs/shared-modules.md
add '# mine' project.just
jq '.rules["eslint/no-plusplus"] = "error"' .oxlintrc.json > x.json && mv x.json .oxlintrc.json
echo 'local edit' >> AGENTS.md
add '// local' src/ui/Button.tsx
add '# local' justfile
commit "chore: local edits"
mine=$(git rev-parse HEAD)
uvx copier recopy --quiet --defaults --overwrite --vcs-ref=HEAD
git diff --exit-code "$mine" -- src ":(exclude)src/ui" docs project.just .oxlintrc.json package.json tsconfig.json
if grep -q 'local edit' AGENTS.md || grep -q '# local' justfile || grep -q '// local' src/ui/Button.tsx; then
  die "copier kept a local edit to a template-owned file"
fi
echo "ok: copier recopy keeps project-owned files and resets template-owned ones"
reset "$init"

echo "== 13b copier update never recreates a project-owned file the project deleted"
# copier update needs the template commit the project came from, so render from a committed copy.
starter=$tmp/starter
git -C "$here" ls-files -co --exclude-standard | while read -r f; do
  [[ -e $here/$f ]] && install -D "$here/$f" "$starter/$f"
done
(cd "$starter" && git init -q && git add -A && git commit -qm "feat: starter")
owned=$(sed -n '/^_skip_if_exists:/,/^$/s/^  - //p' "$here"/copier.yml | tr -d '"')
excluded=$(sed -n "/^_exclude:/,/^_/s/^  - .*'update' %}\(.*\){% endif %}\"\$/\1/p" "$here"/copier.yml)
[[ $owned == "$excluded" ]] || die "copier.yml: _exclude on update must list exactly the _skip_if_exists paths"
upd=$tmp/upd
uvx copier copy --quiet --defaults -d project_name=demo "$starter" "$upd"
(
  cd "$upd" && git init -q -b main && git add -A && git commit -qm "feat: init"
  # A "!" pattern takes template-owned files back out (src/ui): those stay.
  paths=()
  while read -r p; do if [[ $p == '!'* ]]; then paths+=(":(exclude)${p#!}"); else paths+=("$p"); fi; done <<<"$owned"
  git rm -rqf --ignore-unmatch -- "${paths[@]}"
  [[ -e src/ui/Button.tsx ]] || die "fixture: deleting project-owned files removed the template-owned UI kit"
  git commit -qm "chore: drop project-owned files"
  uvx copier update --quiet --defaults 2>/dev/null
  back=$(git status --porcelain)
  [[ -z $back ]] || die "copier update recreated deleted project-owned files: $back"
)
echo "ok: after deleting every project-owned file, copier update leaves them deleted"

echo "== 13d adopting an existing app never deletes or overwrites its own files"
adopt=$tmp/adopt
mkdir -p "$adopt/src" && (
  cd "$adopt" && git init -q -b main
  echo '{"name": "legacy", "private": true, "scripts": {"dev": "vite"}}' > package.json
  echo 'export function App() { return null; }' > src/App.tsx
  echo '<!doctype html><title>legacy</title>' > index.html
  echo 'export default {};' > vite.config.ts
  echo '# legacy' > README.md
  printf 'legacy-out/\n' > .gitignore
  git add -A && git commit -qm "feat: legacy app"
  # The README's adopt command, non-interactive (--overwrite answers copier's conflict prompts).
  uvx copier copy --quiet --defaults --overwrite --vcs-ref=HEAD -d project_name=demo --exclude 'src/**' --exclude '!src/ui/**' "$here" . 2>/dev/null
  git diff --exit-code || die "adopting changed the app's own files"
  [[ -e src/ui/Button.tsx && -e justfile ]] || die "adopting did not add the template's files"
  scripts/seeds.sh >/dev/null
  git diff --exit-code -- package.json src index.html vite.config.ts README.md || die "seeds.sh changed the app's own files"
  { grep -qx 'legacy-out/' .gitignore && grep -qx '.lighthouseci/' .gitignore; } || die "the adopted .gitignore lost a line or lacks the template's"
)
echo "ok: copier copy --overwrite into an existing app keeps package.json, src/, index.html, vite.config.ts, README.md and .gitignore; just setup adds the template's ignore lines"

echo "== 13c a project from the previous starter commit updates to this one and passes every gate"
# The previous commit: where this branch left origin/main (HEAD~1 on main itself).
prev=$(command git -C "$here" merge-base HEAD origin/main 2>/dev/null || true)
[[ -n $prev && $prev != "$(command git -C "$here" rev-parse HEAD)" ]] || prev=$(command git -C "$here" rev-parse HEAD~1)
old=$tmp/old
uvx copier copy --quiet --defaults --vcs-ref="$prev" -d project_name=demo "$here" "$old" 2>/dev/null
(
  cd "$old" && git init -q -b main && git add -A && LEFTHOOK=0 git commit -qm "feat: init"
  uvx copier update --quiet --defaults --vcs-ref=HEAD 2>/dev/null
  just setup >/dev/null
  git add -A && LEFTHOOK=0 git commit -qm "chore: update from the starter"
  git update-ref refs/remotes/origin/main HEAD
  just build >/dev/null 2>&1 || { just build; die "the updated project does not build"; }
  echo "ok: after copier update and just setup the project builds (seeded files: $(git show --name-only --format= HEAD -- src/styles src/routes.ts tests/pages.ts .size-limit.json docs/taste.md public/favicon.svg | tr '\n' ' '))"
  # The CHANGELOG's upgrade steps for files the project owns (config-check names them).
  if ! just config-check >"$log" 2>&1; then
    grep -q "vite.config.ts" "$log" || { cat "$log"; die "config-check failed on the updated project for another reason"; }
    cp "$out/vite.config.ts" vite.config.ts
  fi
  # A light-only app hears it once, and stays whole and light with a reason until its tokens are pairs.
  if ! grep -q 'light-dark(' src/styles/tokens.css; then
    rejects "has one theme (color-scheme: light): give its [0-9]* colors a dark value" scripts/theme-check.sh
    [[ $(wc -l <"$log") == 1 ]] || { cat "$log"; die "theme-check did not give one message"; }
    cp debt.json "$tmp/debt.json"
    jq '.theme = "colors are being chosen"' "$tmp/debt.json" > debt.json
    scripts/theme-check.sh || die "a light-only app with its reason is refused"
    just build >/dev/null 2>&1
    just browser a11y >"$log" 2>&1 || { cat "$log"; die "a light-only app fails the browser checks"; }
    cp "$tmp/debt.json" debt.json
    echo "ok: an updated light-only app gets one message, and passes in light with a reason"
  fi
  cp "$out/index.html" index.html
  cp "$out/tsconfig.json" tsconfig.json
  cp "$out/src/styles/tokens.css" src/styles/tokens.css
  cp "$out/.size-limit.json" .size-limit.json
  just debt >/dev/null 2>&1
  git add -A && LEFTHOOK=0 git commit -qm "chore: upgrade steps"
  git update-ref refs/remotes/origin/main HEAD
  just check >"$log" 2>&1 || { cat "$log"; die "the updated project fails just check"; }
)
echo "ok: with the upgrade steps (vite.config.ts, index.html, tsconfig.json, tokens.css, .size-limit.json, just debt) every gate passes"

echo "== 14 debt mode"
just debt >/dev/null 2>&1
git diff --exit-code oxlint-debt.json
git diff --exit-code debt.json || die "just debt wrote debt for a clean project"
[[ -e .prettierignore ]] && die "just debt listed unformatted files in a clean project"
# An existing app's files, already on origin/main: unformatted, failing lint, CSS and UI kit rules.
legacy=$'export function show(v: unknown): void {\n  console.log(v);\n}\nexport const legacyName = 1;\nexport const   theme = { color: "#ff0066" };'
add "$legacy" src/legacy.ts
printf '[data-x] {\n  color: #fff;\n}\n' > src/legacy.css
add 'import "./legacy.css";' src/main.tsx
commit "feat: an existing app"
git update-ref refs/remotes/origin/main HEAD
rejects "no-console" just lint
rejects "Format issues" just fmt-check
rejects "color-no-hex" just lint-css
rejects "legacy.css: CSS lives in src/ui" just ui-check
just debt
jq -e '.overrides[] | select(.rules["eslint/no-console"] == "off" and .files == ["src/legacy.ts"])' oxlint-debt.json >/dev/null \
  || { cat oxlint-debt.json; die "debt did not list no-console for src/legacy.ts"; }
grep -qx src/legacy.ts .prettierignore || die "debt did not list src/legacy.ts as unformatted"
jq -e '.stylelint["color-no-hex"] == ["src/legacy.css"] and .ui.stylesheets == ["src/legacy.css"] and .ui.imports == ["src/main.tsx"] and .ui.colors == ["src/legacy.ts"]' debt.json >/dev/null \
  || { cat debt.json; die "debt did not list the CSS and UI kit debt"; }
just lint
just unused
just config-check
just fmt-check
just lint-css
just ui-check
echo "ok: debt mode lists what each file fails (lint, format, CSS, UI kit) and the unused export, then the gates pass"
commit "chore: debt"
debt=$(git rev-parse HEAD)
add $'export function shout(v: unknown): void {\n  console.log(v);\n}' src/fresh.ts
rejects "no-console" just lint
add 'export const   spaced = 1;' src/fresh.ts
rejects "Format issues" just fmt-check
printf '[data-x] {\n  color: #fff;\n}\n' > src/fresh.css
rejects "color-no-hex" just lint-css
rejects "fresh.css: CSS lives in src/ui" just ui-check
echo "ok: a new file still gets every rule"
just debt >/dev/null 2>&1
rejects "src/fresh.ts is not on origin/main" just config-check
grep -q "src/fresh.css is not on origin/main" "$log" || { cat "$log"; die "config-check let debt.json list a new stylesheet"; }
echo "ok: debt for a new file fails config-check, even when just debt wrote it"
reset "$debt"
jq '.stylelint["color-no-hex"] = ["src/**"]' debt.json > x.json && mv x.json debt.json
rejects 'lists exact files, not "src/\*\*"' just config-check; reset "$debt"
echo 'src/' >> .prettierignore
rejects 'lists exact files, not "src/"' just config-check; reset "$debt"
# A path with no slash matches that name in every folder (oxfmt, oxlint and stylelint alike).
echo 'vite.config.ts' >> .prettierignore
add 'export const   spaced = 1;' src/vite.config.ts
rejects "vite.config.ts also covers src/vite.config.ts" just config-check; reset "$debt"
echo "ok: a debt entry at the root may not cover a same-named file in a folder"
# Page and UI kit debt match the exact path, so "/" (index.html) next to docs/index.html is fine.
mkdir -p docs && add '<!doctype html>' docs/index.html && commit "chore: docs page"
git update-ref refs/remotes/origin/main HEAD
jq '.pages = {"/": {"fit": true}}' debt.json > x.json && mv x.json debt.json
just config-check >"$log" 2>&1 || { tail -5 "$log"; die "config-check refused page debt for / because docs/index.html exists"; }
git update-ref refs/remotes/origin/main "$debt~1"
echo "ok: page debt for / is not refused because a folder holds another index.html"
reset "$debt"
git rm -q src/legacy.css && sed -i '/legacy.css/d' src/main.tsx
rejects "ui.stylesheets lists src/legacy.css, which passes now" just ui-check
echo "ok: a debt entry that passes now must be removed (the list only shrinks)"
reset "$init"; git update-ref refs/remotes/origin/main HEAD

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

echo "== 18 one-off UI: raw elements, className and style are lint errors outside src/ui"
add $'export function Promo() {\n  return <div>Sale</div>;\n}' src/Promo.tsx
rejects "forbid-elements" just lint; reset "$init"
add $'export function Promo() {\n  return <section className="promo">Sale</section>;\n}' src/Promo.tsx
rejects "No one-off styling" just lint; reset "$init"
add $'export function Swatch() {\n  return <span style={{ padding: 4 }}>x</span>;\n}' src/ui/Swatch.tsx
rejects "No inline styles" just lint; reset "$init"
add $'const hero = { style: { color: "hotpink" }, className: "hero" };\nexport function Promo() {\n  return <section {...hero}>Sale</section>;\n}' src/Promo.tsx
rejects "jsx-props-no-spreading" just lint; reset "$init"
for el in style script canvas; do
  printf 'export function Raw() {\n  return <%s>{""}</%s>;\n}\n' "$el" "$el" > src/Raw.tsx
  rejects "<$el> is forbidden" just lint; reset "$init"
done
add $'export function Raw() {\n  return <section dangerouslySetInnerHTML={{ __html: "<b>x</b>" }} />;\n}' src/Raw.tsx
rejects "no-danger" just lint; reset "$init"

echo "== 19 CSS lint: tokens only, reduced motion, no stylesheet suppressions"
printf '[data-ui="bad"] {\n  color: #fff;\n}\n' > src/ui/bad.css
rejects "color-no-hex" just lint-css; reset "$init"
printf '[data-ui="bad"] {\n  padding: 12px;\n}\n' > src/ui/bad.css
rejects "declaration-strict-value" just lint-css; reset "$init"
printf '[data-ui="bad"] {\n  animation-name: spin;\n}\n' > src/ui/bad.css
rejects "media-prefers-reduced-motion" just lint-css; reset "$init"
# A project whose tokens.css lacks a token the kit reads (the status tones came after it was seeded) hears which.
sed -i '/--color-success-surface:/d' src/styles/tokens.css
rejects "color-success-surface" just lint-css; reset "$init"
printf '/* stylelint-disable */\n[data-ui="bad"] {\n  padding: 12px;\n}\n' > src/ui/bad.css
rejects "suppression comment" just config-check; reset "$init"
echo '{"rules": {}}' > .stylelintrc.json
rejects ".stylelintrc.json: lint config lives" just config-check; reset "$init"

printf '[data-ui="bad"] {\n  color: light-dark(var(--color-border), var(--color-input));\n}\n' > src/ui/bad.css
rejects "function-disallowed-list" just lint-css; reset "$init"
printf '@media (prefers-color-scheme: dark) {\n  [data-ui="bad"] {\n    color: var(--color-border);\n  }\n}\n' > src/ui/bad.css
rejects "media-feature-name-disallowed-list" just lint-css; reset "$init"

echo "== 19b a light and a dark theme that follow the system"
tokens=src/styles/tokens.css
sed -i 's|--color-tint: .*|--color-tint: oklch(94% 0.04 264deg);|' "$tokens"
rejects "color-tint needs a value for both themes" just config-check; reset "$init"
sed -i 's|^  --shadow-sm: .*|  --shadow-sm: 0 1px 2px oklch(0% 0 0deg / 6%);|' "$tokens"
rejects "shadow-sm needs a value for both themes" just config-check; reset "$init"
sed -i 's|^  --color-tint: .*|&\n  --brand: oklch(50% 0.2 20deg);|' "$tokens"
rejects "brand needs a value for both themes" just config-check; reset "$init"
sed -i 's|color-scheme: light dark;|color-scheme: light;|' "$tokens"
rejects ":root must set color-scheme: light dark, not light" just config-check; reset "$init"
sed -i '/name="color-scheme"/d' index.html
rejects "index.html: add <meta name=\"color-scheme\"" just config-check; reset "$init"
sed -i 's|--color-background: light-dark(oklch(100% 0 0deg), |--color-background: light-dark(oklch(97% 0.01 90deg), |' "$tokens"
rejects 'content="oklch(97% 0.01 90deg)"' just config-check; reset "$init"
printf '\n:root[data-theme="dark"] {\n  color-scheme: dark;\n}\n' >> "$tokens"
{ just config-check && just lint-css; } >"$log" 2>&1 || { cat "$log"; die "a theme switch that sets color-scheme on the root is refused"; }
reset "$init"
echo '{"theme": "no time"}' > debt.json
rejects "tokens.css is half dark" scripts/theme-check.sh; reset "$init"
sed -i -E 's/light-dark\((oklch\([^)]*\)), oklch\([^)]*\)\)/\1/; s/color-scheme: light dark/color-scheme: light/' "$tokens"
echo '{"theme": "no time"}' > debt.json
rejects "origin/main has both themes" just config-check; reset "$init"
printf '\n:root:root {\n  color-scheme: light;\n}\n' >> "$tokens"
just lint-css >/dev/null || die "fixture: stylelint already refuses a second scheme"
rejects ":root must set color-scheme: light dark, not light" just config-check; reset "$init"
# Contrast axe does not see: under the pointer, disabled, outlines and the focus ring; each theme on its own.
sed -i 's|--color-primary-hover: light-dark(oklch(36% 0.17 264deg)|--color-primary-hover: light-dark(oklch(60% 0.17 264deg)|' "$tokens"
rejects "primary-foreground on --color-primary-hover has .* in the light theme; it needs 7:1" just config-check; reset "$init"
sed -i 's|oklch(63% 0.022 265deg)|oklch(40% 0.022 265deg)|' "$tokens"
rejects "color-input on --color-background has .* in the dark theme; it needs 3:1" just config-check; reset "$init"
echo "ok: every color is a pair, the pages say so, and a theme switch can be added"

echo "== 20 UI kit rules (ui-check)"
just ui-check
add $'import { Button } from "@ui-sdk/react/button";\nexport const Raw = Button;' src/Raw.ts
rejects "import ui-sdk only in src/ui" just ui-check; reset "$init"
add '[data-x] { color: red; }' src/promo.css
rejects "CSS lives in src/ui" just ui-check; reset "$init"
add $'import "./ui/card.css";\nexport const n = 1;' src/promo.ts
rejects "only src/ui imports stylesheets" just ui-check; reset "$init"
add $'export function Chip() {\n  return <span data-ui="chip">chip</span>;\n}' src/ui/Chip.tsx
rejects "Chip, with every variant, in the gallery" just ui-check; reset "$init"
add 'export const brand = "#ff0066";' src/config.ts
rejects "literal color" just ui-check; reset "$init"
add 'export const brand = "hotpink";' src/config.ts
rejects "CSS color name" just ui-check; reset "$init"
add 'export const theme = { backgroundColor: "red" };' src/config.ts
rejects "CSS color name" just ui-check; reset "$init"
add $'// A hash like (`#abc` gives `abc`), and /* "#fff" */ in a comment.\nexport const status = "red";\nexport const angle = "tan";' src/config.ts
just ui-check || die "ui-check flagged a comment or a color word that is no color"
echo "ok: comments and everyday words (\"red\" status) pass; a color name as a color value fails"
reset "$init"
add $'import { createElement } from "react";\nexport const box = createElement("div");' src/box.ts
rejects "not createElement" just ui-check; reset "$init"
add $'import { jsx } from "react/jsx-runtime";\nexport const box = jsx("div", {});' src/box.ts
rejects "not createElement" just ui-check; reset "$init"
add $'const Box = "div";\nexport function Promo() {\n  return <Box>Sale</Box>;\n}' src/Promo.tsx
just lint >/dev/null || die "fixture: oxlint already catches a tag alias"
rejects "alias of a banned tag" just ui-check; reset "$init"
mkdir -p styles && echo '[data-x] { margin: 7px; }' > styles/x.css
rejects "styles/x.css: CSS lives in src/ui" just ui-check; reset "$init"
add $'import sheet from "../styles/x.css?inline";\nexport const css = sheet;' src/promo.ts
rejects "only src/ui imports stylesheets" just ui-check; reset "$init"

fi
if runs browser; then
echo "== 21 bundle size budget"
just build >/dev/null 2>&1
just size >/dev/null
printf 'export const blob = "%s";\n' "$(head -c 300000 /dev/urandom | base64 -w0)" > src/blob.ts
sed -i 's|^import { appName } from "./config";|import { blob } from "./blob";\nimport { appName } from "./config";|; s|<Heading level={1}>{appName}</Heading>|<Heading level={1}>{appName + blob.slice(0, 0)}</Heading>|' src/App.tsx
just build >/dev/null 2>&1
rejects "exceeded" just size; reset "$init"

echo "== 22 browser checks: section fit, accessibility, HTML, links, console errors"
browser_rejects() { # browser_rejects SPEC WHY: build the bad example and run that spec of the browser checks
  just build >/dev/null 2>&1
  rejects "$2" just browser "$1"
  reset "$init"
}
# Text breaks long words, so the overflow comes from what keeps to one line: a button-looking link.
sed -i 's|<Link href="/gallery.html">gallery</Link>|<Link href="/gallery.html" variant="primary">Supercalifragilisticexpialidociousandthensomemoretexttorunofftheedge</Link>|' src/App.tsx
browser_rejects fit "scrolls sideways"
sed -i 's|light-dark(oklch(40% 0.02 265deg),|light-dark(oklch(75% 0.02 265deg),|' src/styles/tokens.css
browser_rejects a11y "color-contrast"
# The same page in the dark theme: a color only dark gets wrong, and an app that ignores the system setting.
sed -i 's|oklch(79% 0.018 265deg)|oklch(45% 0.018 265deg)|' src/styles/tokens.css
browser_rejects a11y "dark theme: color-contrast"
sed -i 's|^  background: var(--color-background);|  background: var(--color-primary-foreground);|; s|--color-primary-foreground: light-dark(.*|--color-primary-foreground: light-dark(oklch(100% 0 0deg), oklch(100% 0 0deg));|' src/ui/base.css src/styles/tokens.css
browser_rejects a11y "ground does not change with the system setting"
sed -i 's|<Heading level={1}>{appName}</Heading>|<Heading level={1}>{appName}</Heading>\n      <Heading level={1}>Again</Heading>|' src/App.tsx
browser_rejects html "heading-level"
sed -i 's|href="/gallery.html"|href="/missing.html"|' src/App.tsx
browser_rejects html "broken link: /missing.html"
sed -i 's|^export function App() {|export function App() {\n  console.error("render failed");|' src/App.tsx
browser_rejects a11y "console error: render failed"
# A page that throws becomes the error screen, and the thrown error still fails the check.
sed -i 's|^export function App() {|export function App() {\n  if (appName !== "") {\n    throw new Error("no such order");\n  }|' src/App.tsx
just build >/dev/null 2>&1
rejects "console error: Error: no such order" just browser a11y
just browser html >"$log" 2>&1 || { cat "$log"; die "the error screen's HTML is not valid"; }
echo "ok: a page that throws shows a valid error screen"
reset "$init"
# `vite preview` sends a strict policy: without the csp-nonce tag ui-sdk writes <style> elements, which it blocks (an
# empty toast region then shows the browser's own black box on every page).
sed -i '/csp-nonce/d' gallery.html
browser_rejects a11y "console error: Applying inline style violates"
sed -i 's|  flex-wrap: nowrap;|  flex-wrap: wrap;|' src/ui/shell.css
browser_rejects fit "AppShell nav links wrap"
sed -i 's|shown.current = revealCurrent(navRef.current, shown.current);|shown.current = null;|' src/ui/AppShell.tsx
browser_rejects fit "AppShell current nav link scrolled out of view"
# Suggestions show only while their list is open, so axe must open each list to see faint ones.
sed -i 's|^\[data-ui="option"\] {$|&\n  color: var(--color-border);|' src/ui/options.css
browser_rejects a11y "popup [0-9]*: color-contrast"
# The a11y check opens menus too: a faint item shows only while its menu is open.
printf '[data-ui="options"] [data-ui="menu-item"] {\n  color: var(--color-border);\n}\n' >> src/ui/menu.css
browser_rejects a11y "popup [0-9]*: color-contrast"

# axe runs in the page itself, which cannot see into another site's frame; a page with frames takes the slower way.
mkdir -p public
echo '<!doctype html><html lang="en"><head><title>Frame</title></head><body><main><h1 style="color: #aaa">Faint</h1></main></body></html>' > public/frame.html
sed -i '/preview: { headers/d; /^const policy = \[/,/^\]/d' vite.config.ts # the policy blocks other sites' frames
sed -i 's|<main id="root"></main>|<main id="root"></main>\n    <iframe title="Frame" src="http://localhost:4398/frame.html"></iframe>|' index.html
browser_rejects a11y "color-contrast.*iframe h1"

# axe reads a dialog's colors only once it has faded in (CI failed on the close button mid-fade).
sed -i 's|--duration-fast: 150ms;|--duration-fast: 3000ms;|' src/styles/tokens.css
just build >/dev/null 2>&1
just browser a11y >/dev/null || { just browser a11y; die "axe checked a dialog before its fade-in finished"; }
echo "ok: with a 3 s dialog fade, axe waits for it"
reset "$init"

echo "== 22b browser debt: a page origin/main has may list the checks it fails for now"
sed -i 's|light-dark(oklch(40% 0.02 265deg),|light-dark(oklch(75% 0.02 265deg),|' src/styles/tokens.css
echo '{"pages": {"/": {"axe": ["color-contrast"]}, "/gallery.html": {"axe": ["color-contrast"]}}}' > debt.json
just config-check
just build >/dev/null 2>&1
just browser a11y >/dev/null
echo "ok: with color-contrast listed for its pages, the low-contrast tokens pass the browser checks"
echo '{"pages": {"/": {"axe": ["color-contrast"]}}}' > debt.json
rejects "color-contrast" just browser a11y
echo "ok: a page without the entry still fails"
reset "$init"
jq -n '{pages: {"/new.html": {fit: true}}}' > debt.json
rejects "new.html is not on origin/main" just config-check; reset "$init"
echo '{"pages": {"/": {"fit": false}}}' > debt.json
rejects "use fit/links: true" just config-check; reset "$init"

echo "== 23 Lighthouse budgets"
# Lighthouse tests `vite preview`, as `just browser` does, so an app's preview middleware (a dev stub API) answers.
add 'void fetch("/version");' src/main.tsx
just build >/dev/null 2>&1
rejects "best-practices" scripts/lighthouse.sh --collect.numberOfRuns=1
sed -i 's|plugins: \[react()\],|plugins: [react(), { name: "stub", configurePreviewServer(s) { s.middlewares.use("/version", (_q, r) => { r.end("1"); }); } }],|' vite.config.ts
just build >/dev/null 2>&1
scripts/lighthouse.sh --collect.numberOfRuns=1 >"$log" 2>&1 || { cat "$log"; die "lighthouse did not run the app's preview middleware"; }
echo "ok: lighthouse runs against vite preview, preview middleware included"
# A vite.config.ts that quiets the log must not hide the "Local" line Lighthouse waits for (it would stall 60 s).
sed -i 's|appType: "mpa",|appType: "mpa",\n  logLevel: "warn",|' vite.config.ts
scripts/lighthouse.sh --collect.numberOfRuns=1 >"$log" 2>&1 || { cat "$log"; die "lighthouse failed with logLevel warn"; }
grep -q "Timed out waiting for the server" "$log" && { cat "$log"; die "lighthouse waited out the preview server: vite.config.ts logLevel hid its ready line"; }
echo "ok: lighthouse sees vite preview ready when vite.config.ts quiets the log"
reset "$init"
sed -i 's|<main id="root"></main>|<img src="/favicon.svg" alt="" />\n    <main id="root"></main>|' index.html
just build >/dev/null 2>&1
rejects "unsized-images" scripts/lighthouse.sh --collect.numberOfRuns=1
echo '{"pages": {"/": {"lighthouse": ["unsized-images"]}}}' > debt.json
scripts/lighthouse.sh --collect.numberOfRuns=1 >/dev/null 2>&1 || die "lighthouse failed with unsized-images listed as debt"
echo "ok: an assertion listed as debt is off"
echo '{"pages": {"/": {"lighthouse": ["unsized-image"]}}}' > debt.json
rejects "names no budget" scripts/lighthouse.sh --collect.numberOfRuns=1
reset "$init"
# A stand-in for lhci: fails the assertions of $LH_FAILED on a machine of speed $LH_SPEED, counting its runs.
mv node_modules/.bin/lhci node_modules/.bin/lhci.real
cat > node_modules/.bin/lhci <<'SH'
#!/usr/bin/env bash
rm -rf .lighthouseci; mkdir .lighthouseci # as lhci does, so no report of an earlier run counts
echo run >> node_modules/.lhci-runs
printf '{"environment": {"benchmarkIndex": %s}}' "$LH_SPEED" > .lighthouseci/lhr-1.json
printf '%s' "$LH_FAILED" > .lighthouseci/assertion-results.json
[[ $LH_FAILED == '[]' ]]
SH
chmod +x node_modules/.bin/lhci
slow='[{"auditId": "categories", "auditProperty": "performance", "level": "error", "passed": false}, {"auditId": "total-blocking-time", "level": "error", "passed": false}]'
shift_too='[{"auditId": "total-blocking-time", "level": "error", "passed": false}, {"auditId": "cumulative-layout-shift", "level": "error", "passed": false}]'
quiet=$tmp/quiet; echo "some avg10=0.00 avg60=0.00 avg300=0.00 total=5" > "$quiet"; export LIGHTHOUSE_PRESSURE_FILE=$quiet
runs_of() { rm -f node_modules/.lhci-runs; if "$@" >"$log" 2>&1; then die "lighthouse passed with failed budgets"; fi; wc -l < node_modules/.lhci-runs; }
[[ $(LH_SPEED=400 LH_FAILED=$slow runs_of scripts/lighthouse.sh) == 2 ]] || die "lighthouse did not measure again on a busy machine"
grep -q "machine busy, so this is no proof of a regression" "$log" || { cat "$log"; die "lighthouse did not say the machine was busy"; }
[[ $(LH_SPEED=2000 LH_FAILED=$slow runs_of scripts/lighthouse.sh) == 1 ]] || die "lighthouse repeated a real regression"
grep -q "machine busy" "$log" && { cat "$log"; die "lighthouse blamed a fast machine"; }
[[ $(LH_SPEED=400 LH_FAILED=$shift_too runs_of scripts/lighthouse.sh) == 1 ]] || die "lighthouse excused a layout shift on a busy machine"
grep -q "machine busy" "$log" && { cat "$log"; die "lighthouse blamed the machine for a layout shift"; }
# A fast machine shared with other work: the stand-in adds an hour of waiting to the count.
# shellcheck disable=SC2016 # the stand-in expands it
sed -i '2i echo "some avg10=0.00 avg60=0.00 avg300=0.00 total=3600000000" > "$LIGHTHOUSE_PRESSURE_FILE"' node_modules/.bin/lhci
LH_SPEED=2000 LH_FAILED=$slow runs_of scripts/lighthouse.sh >/dev/null
grep -q "machine busy" "$log" || { cat "$log"; die "lighthouse did not see that the machine was shared"; }
unset LIGHTHOUSE_PRESSURE_FILE
mv node_modules/.bin/lhci.real node_modules/.bin/lhci
rm -rf .lighthouseci node_modules/.lhci-runs
echo "ok: timings that fail on a slow or shared machine are measured again and reported as machine busy; layout shift, or a fast machine, fails at once"

fi
if runs source; then
echo "== 24 dependency audit"
jq '.dependencies["lodash"] = "4.17.20"' package.json > x.json && mv x.json package.json
bun install --silent
rejects "lodash" just audit
ids=$({ bun audit --json 2>/dev/null || true; } | jq -c '[.[][] | select(.severity == "high" or .severity == "critical") | .url | split("/") | last] | unique')
jq -n --argjson ids "$ids" '{audit: ($ids | map({key: ., value: {reason: "only in a test fixture", issue: "#0"}}) | from_entries)}' > debt.json
just config-check >/dev/null
just audit >/dev/null 2>&1 || { just audit; die "audit failed with every advisory listed as debt"; }
echo "ok: advisories listed with a reason and an issue pass"
jq '.audit[] |= {reason: "", issue: "#0"}' debt.json > x.json && mv x.json debt.json
rejects "needs a \"reason\"" just audit
rejects "needs a \"reason\"" just config-check
git checkout -q package.json bun.lock && bun install --silent
jq -n --argjson ids "$ids" '{audit: ($ids | map({key: ., value: {reason: "fixed", issue: "#0"}}) | from_entries)}' > debt.json
rejects "no longer applies" just audit
reset "$init"
# bun audit exits 1 with no report when the registry is unreachable or the lockfile is missing.
rejects "bun audit gave no report" env BUN_CONFIG_REGISTRY=http://127.0.0.1:9/ just audit
echo "ok: audit fails when it cannot fetch the advisories"

echo "== 25 UI edits wait for the brief"
edit() { echo "{\"tool_input\": {\"file_path\": \"$out/$1\"}}" | .claude/hooks/require-brief.sh; }
rejects "Blocked: write docs/brief.md" edit src/App.tsx
edit src/config.ts
printf '# Brief\n\nA demo.\n' > docs/brief.md
printf '# Taste\n\nPlain.\n' > docs/taste.md
edit src/App.tsx
echo "ok: the hook blocks src/App.tsx until docs/brief.md and docs/taste.md are written, and never blocks src/config.ts"
reset "$init"

echo "== 26 Stop hook lints changed CSS too"
printf '[data-ui="bad"] {\n  color: #fff;\n}\n' > src/ui/bad.css
rejects "color-no-hex" hook; reset "$init"

echo "== 27 required checks only on a new repo"
stub=$tmp/stub
mkdir -p "$stub"
cat > "$stub/gh" <<'GH'
#!/usr/bin/env bash
# A stand-in for gh: answers from $GH_CREATED, $GH_RULESETS and $GH_PROTECTED, never calls GitHub.
case "$*" in
  *"--jq .created_at"*) echo "$GH_CREATED" ;;
  *"--jq .default_branch"*) echo main ;;
  *"/rulesets --jq length"*)
    [[ $GH_RULESETS != plan ]] || { echo "gh: Upgrade to GitHub Pro or make this repository public to enable this feature. (HTTP 403)" >&2; exit 1; }
    echo "$GH_RULESETS" ;;
  *"--jq .visibility"*) echo "$GH_VISIBILITY" ;;
  *"/actions/variables/$GH_SET "*) echo '["mine"]' ;;
  *"/actions/variables/"*) echo "gh: Not Found (HTTP 404)" >&2; exit 1 ;;
  "variable set"*) echo "$*" >> "$GH_LOG" ;;
  *"/protection"*)
    case $GH_PROTECTED in
      1) echo '{}' ;;
      0) echo "gh: Branch not protected (HTTP 404)" >&2; exit 1 ;;
      *) echo "gh: Must have admin rights to Repository. (HTTP 403)" >&2; exit 1 ;;
    esac ;;
  *) echo "stub gh: unexpected call: $*" >&2; exit 3 ;;
esac
GH
chmod +x "$stub/gh"
now=$(date -u +%Y-%m-%dT%H:%M:%SZ)
export GH_RULESETS=0 GH_PROTECTED=0 GH_SET=none GH_LOG=$tmp/gh.log GH_VISIBILITY=private
GH_CREATED=2020-01-01T00:00:00Z PATH=$stub:$PATH rejects "not a new repo" scripts/require-checks.sh demo/app --dry-run
GH_CREATED=$now GH_RULESETS=1 PATH=$stub:$PATH rejects "already has a ruleset" scripts/require-checks.sh demo/app --dry-run
GH_CREATED=$now GH_PROTECTED=1 PATH=$stub:$PATH rejects "already has branch protection" scripts/require-checks.sh demo/app --dry-run
GH_CREATED=$now GH_PROTECTED=403 PATH=$stub:$PATH rejects "cannot read branch protection" scripts/require-checks.sh demo/app --dry-run
GH_CREATED=$now PATH=$stub:$PATH scripts/require-checks.sh demo/app --dry-run > "$log"
jq -e '[.rules[0].parameters.required_status_checks[].context] == ["react / check", "react / browser", "react / lighthouse", "react / commits", "react / secrets"]' "$log" >/dev/null \
  || { cat "$log"; die "require-checks would not require the CI jobs"; }
echo "ok: on a new repo it requires react / check, browser, lighthouse, commits and secrets"

GH_CREATED=$now GH_RULESETS=plan PATH=$stub:$PATH rejects "GitHub offers none for demo/app" scripts/require-checks.sh demo/app
echo "ok: on a plan without merge rules it says so"

echo "== 27b setup-repo names the runners and asks before it changes anything"
git remote add origin git@github.com:demo/app.git
setup() { PATH=$stub:$PATH scripts/setup-repo.sh "$@"; }
: > "$GH_LOG"
rejects "name the runners" setup
GH_RULESETS=plan setup --heavy '["big"]' --light '["small"]' <<<n >"$log" 2>&1 && die "setup-repo went on after a no"
grep -q "GitHub offers none" "$log" || { cat "$log"; die "setup-repo hides that nothing stops a merge"; }
[[ ! -s $GH_LOG ]] || die "setup-repo changed a variable after a no"
rejects "takes JSON" setup --heavy big
GH_SET=RUNNER_LIGHT setup --heavy '["big"]' <<<y >"$log" 2>&1 || { cat "$log"; die "setup-repo failed"; }
[[ $(cat "$GH_LOG") == 'variable set RUNNER_HEAVY --repo demo/app --body ["big"]' ]] || { cat "$GH_LOG"; die "setup-repo set other variables than the one that changes"; }
grep -qs lefthook .git/hooks/pre-commit || die "setup-repo did not install the hooks"
: > "$GH_LOG"
GH_VISIBILITY=public setup <<<y >"$log" 2>&1
[[ $(grep -c 'body ubuntu-latest' "$GH_LOG") == 2 ]] || { cat "$GH_LOG"; die "a public repo did not get ubuntu-latest"; }
echo "ok: setup-repo sets what changes, after a yes, and says when no merge rule exists"
rm .git/hooks/*; git remote remove origin

echo "== 17 monorepo: the app in a subfolder beside a server"
mono=$tmp/mono
mkdir -p "$mono" && cd "$mono" && git init -q -b main
printf '[package]\nname = "server"\n' > Cargo.toml
render "$mono/web" -d repo_subdir=web
[[ -e web/.github ]] && die "a subfolder app rendered its own .github (GitHub only reads the repo root's)"
(cd web && bun install --silent)
[[ -e lefthook.yml || -e .git/hooks/pre-commit ]] && die "installing the app's packages touched the repo root's git hooks"
echo "ok: bun install in web/ leaves the repo root's git hooks alone"
(cd web && just unused >/dev/null && just deps-check)
echo "ok: the app leaves lefthook to the root (knip finds no unused lefthook before the root's hooks exist)"
(
  cd web
  cp package.json bun.lock "$tmp"/
  jq 'del(.trustedDependencies)' package.json > x.json && mv x.json package.json
  rejects '"trustedDependencies": \[\]' just deps-check
  jq '.devDependencies.lefthook = "^2.3.3"' package.json > x.json && mv x.json package.json
  rejects "lefthook: the repo root's lefthook" just deps-check
  just deps >/dev/null 2>&1
  just deps-check
  cp "$tmp"/package.json "$tmp"/bun.lock .
  bun install --silent
)
echo "ok: deps-check keeps a subfolder app's trustedDependencies empty and lefthook out; just deps fixes both"
# A Rust root's .editorconfig (indent 4) must not change how the app is formatted.
printf 'root = true\n[*]\nindent_style = space\nindent_size = 4\nmax_line_length = 80\n' > .editorconfig
rejects "no workflow calls the starter's react-ci.yml for web" bash -c 'cd web && just wiring'
for want in "the root lefthook.yml does not extend" "has no bun entry for /web" "does not run web/.claude/hooks/lint-changed.sh on SubagentStop"; do
  grep -q "$want" "$log" || { cat "$log"; die "wiring did not say: $want"; }
done
(cd web && just wire && just wiring) || die "just wire did not wire the app in"
actionlint .github/workflows/demo.yml
[[ $(yq '.jobs.demo.with | keys | join(" ")' .github/workflows/demo.yml) == "working-directory runs-on-heavy runs-on-lighthouse runs-on-light" ]] \
  || die "the root workflow does not pass the folder and the runner classes"
yq -i 'del(.updates[0].ignore[0])' .github/dependabot.yml
rejects "must ignore the packages the template sets" bash -c 'cd web && just wiring'
cp web/.config/root/dependabot.yml .github/dependabot.yml
jq 'del(.permissions.deny[0])' .claude/settings.json > x.json && mv x.json .claude/settings.json
rejects "does not deny skipping the git hooks: Bash(git commit --no-verify" bash -c 'cd web && just wiring'
cp web/.config/root/claude-settings.json .claude/settings.json
echo '# mine' > lefthook.yml
(cd web && just wire >/dev/null)
[[ $(cat lefthook.yml) == '# mine' ]] || die "just wire changed a root file that existed"
echo "ok: just wire adds the root files a subfolder app needs, and just wiring fails without them"
printf 'extends:\n  - web/lefthook.yml\npre-commit:\n  jobs:\n    - name: gitleaks\n      run: gitleaks git --pre-commit --staged --redact --no-banner\n' > lefthook.yml
[[ $(lefthook dump | grep -c 'name: gitleaks') == 1 ]] || { lefthook dump; die "a root gitleaks job and the app's both run"; }
echo "ok: a root job named like the app's (gitleaks) runs once"
git add -A
git commit -qm "feat: init"
lefthook install >/dev/null
git update-ref refs/remotes/origin/main HEAD
(cd web && just check >/dev/null)
echo "ok: every gate passes inside web/, beside a root .editorconfig with indent 4"
git clean -fdq -e node_modules -e coverage
# lefthook takes the pushed files from @{push} (with no upstream it takes every file).
git config remote.origin.url "$mono/.git" && git config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
git config branch.main.remote origin && git config branch.main.merge refs/heads/main
git update-ref refs/remotes/origin/main HEAD
prepush() { # prints lefthook's log to $log
  echo "refs/heads/main $(git rev-parse HEAD) refs/heads/main $(git rev-parse HEAD~1)" | lefthook run pre-push origin x > "$log" 2>&1
}
echo 'fn main() {}' > main.rs && git add -A && git commit -qm "feat: server only"
prepush
grep -q "no matching push files" "$log" || { cat "$log"; die "a server-only push ran the app's pre-push lint"; }
git reset -q --hard HEAD~1
add 'export const more = 1;' web/src/config.ts && add '/* more */' web/src/ui/base.css && git add -A && git commit -qm "feat: app change"
prepush || true
grep -q "no matching push files" "$log" && { cat "$log"; die "a push that changes the app skipped its pre-push lint"; }
for gate in typecheck lint lint-css ui-check; do
  grep -q "demo-$gate" "$log" || { cat "$log"; die "a push that changes the app did not run $gate"; }
done
git reset -q --hard HEAD~1
add $'\n.a {\n  color: #fff;\n}' web/src/ui/base.css && git add -A && git commit -qm "feat: literal color"
prepush && { cat "$log"; die "a push with a literal color in its CSS passed"; }
grep -q "literal\|#fff" "$log" || { cat "$log"; die "the push did not fail on the literal color"; }
echo "ok: a push with a literal color in its CSS fails on stylelint"
for hook in pre-commit pre-push; do
  [[ $(yq ".\"$hook\".parallel" web/lefthook.yml) == true ]] || die "the $hook jobs do not run in parallel"
done
echo "ok: the app's pre-push lint runs when a push changes its files and skips a server-only push"
git reset -q --hard HEAD~1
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

fi

echo "$part gates proven${KEEP:+ (kept: $tmp)}"
