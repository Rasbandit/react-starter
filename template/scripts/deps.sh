#!/usr/bin/env bash
# The template's packages must be in package.json and installed at a version inside the template's
# range: .config/deps.json (runtime: React, ui-sdk) and .config/dev-deps.json (tools). package.json
# is project-owned, so `copier update` cannot add them.
# A subfolder app (web/ in a monorepo) gets its git hooks from the repo root's lefthook, so it must
# not list lefthook (knip would call it unused, and its postinstall would hook the app folder), and
# it needs "trustedDependencies": [] so bun runs no package's install scripts by default.
# Usage: deps.sh          add or raise what is missing (bun add, bun add -d)
#        deps.sh --check  fail and list what is missing
set -euo pipefail
cd "$(dirname "$0")/.."
# Prints pkg@range for each package of the given list that package.json lacks or node_modules has
# out of range.
script=$(cat <<'JS'
  const want = await Bun.file(process.argv[1]).json();
  if (process.env.SUBFOLDER) delete want.lefthook;
  const pkg = await Bun.file("package.json").json();
  const have = { ...pkg.dependencies, ...pkg.devDependencies };
  for (const [name, range] of Object.entries(want)) {
    const f = Bun.file(`node_modules/${name}/package.json`);
    const installed = (await f.exists()) ? (await f.json()).version : null;
    // Another package under the tool's name (npm:, file:, a repo) would pass for it.
    const isOther = process.argv[1].endsWith("dev-deps.json") && /^(npm|file|link|git|github|https?|\.)|\//.test(have[name] ?? "");
    if (!(name in have) || isOther || installed === null || !Bun.semver.satisfies(installed, range)) {
      console.log(`${name}@${range}`);
    }
  }
JS
)
# repo_subdir from copier's answers ("." when the app is the whole repo).
subfolder=$(sed -n "s/^repo_subdir: *['\"]\{0,1\}\([^'\"]*\).*/\1/p" .copier-answers.yml 2>/dev/null || true)
[[ $subfolder != . ]] || subfolder=
export SUBFOLDER=$subfolder
status=0
changed=$(jq -r --slurpfile tools .config/dev-deps.json '[(.patchedDependencies // {}), (.overrides // {}), (.resolutions // {})] | map(keys[]) | .[] | sub("(?<=.)@.*$"; "") | select(in($tools[0]))' package.json)
if [[ -n $changed ]]; then
  echo "package.json patches or overrides a tool that runs the gates; remove it: ${changed//$'\n'/ }" >&2
  status=1
fi
if [[ -n $subfolder ]]; then
  if jq -e '.devDependencies.lefthook or .dependencies.lefthook' package.json >/dev/null; then
    if [[ ${1:-} == --check ]]; then
      echo "lefthook: the repo root's lefthook runs this subfolder app's hooks; remove it (run 'just deps')" >&2
      status=1
    else
      bun remove lefthook
    fi
  fi
  if ! jq -e '.trustedDependencies == []' package.json >/dev/null; then
    if [[ ${1:-} == --check ]]; then
      echo 'package.json: a subfolder app needs "trustedDependencies": [] (run '"'just deps'"')' >&2
      status=1
    else
      jq '.trustedDependencies = []' package.json > package.json.tmp && mv package.json.tmp package.json
      echo 'deps: set "trustedDependencies": [] in package.json' >&2
    fi
  fi
fi
for list in .config/deps.json .config/dev-deps.json; do
  out=$(bun -e "$script" "$list")
  [[ -n $out ]] || continue
  mapfile -t missing <<<"$out"
  if [[ ${1:-} == --check ]]; then
    echo "template packages missing or out of range (run 'just deps'): ${missing[*]}" >&2
    status=1
  elif [[ $list == .config/dev-deps.json ]]; then
    bun add -d "${missing[@]}"
  else
    bun add "${missing[@]}"
  fi
done
exit "$status"
