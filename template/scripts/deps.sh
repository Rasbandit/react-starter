#!/usr/bin/env bash
# The template's tools (.config/dev-deps.json) must be in package.json and installed at a version
# inside the template's range. package.json is project-owned, so `copier update` cannot add them.
# Usage: deps.sh          add or raise what is missing (bun add -d)
#        deps.sh --check  fail and list what is missing
set -euo pipefail
cd "$(dirname "$0")/.."
# Prints pkg@range for each template tool that package.json lacks or node_modules has out of range.
script=$(cat <<'JS'
  const want = await Bun.file(".config/dev-deps.json").json();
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
out=$(bun -e "$script")
[[ -n $out ]] || exit 0
mapfile -t missing <<<"$out"
if [[ ${1:-} == --check ]]; then
  echo "template tools missing or out of range (run 'just deps'): ${missing[*]}" >&2
  exit 1
fi
bun add -d "${missing[@]}"
