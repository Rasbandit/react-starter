#!/usr/bin/env bash
# The template's packages must be in package.json and installed at a version inside the template's
# range: .config/deps.json (runtime: React, ui-sdk) and .config/dev-deps.json (tools). package.json
# is project-owned, so `copier update` cannot add them.
# Usage: deps.sh          add or raise what is missing (bun add, bun add -d)
#        deps.sh --check  fail and list what is missing
set -euo pipefail
cd "$(dirname "$0")/.."
# Prints pkg@range for each package of the given list that package.json lacks or node_modules has
# out of range.
script=$(cat <<'JS'
  const want = await Bun.file(process.argv[1]).json();
  const pkg = await Bun.file("package.json").json();
  const have = { ...pkg.dependencies, ...pkg.devDependencies };
  for (const [name, range] of Object.entries(want)) {
    const f = Bun.file(`node_modules/${name}/package.json`);
    const installed = (await f.exists()) ? (await f.json()).version : null;
    if (!(name in have) || installed === null || !Bun.semver.satisfies(installed, range)) {
      console.log(`${name}@${range}`);
    }
  }
JS
)
status=0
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
