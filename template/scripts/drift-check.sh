#!/usr/bin/env bash
# Fails when a template-owned file differs from the starter's, so a gate cannot be softened in the project. CI
# (react-ci.yml) renders the starter at this app's _commit and runs that copy of this script, not the project's.
# Also fails on a file in src/ui the starter does not have (lint lets that folder write raw markup), and on a just setting
# or an exported variable in project.just: `set shell := ["true"]` there makes every gate pass without running.
# A difference the project means to keep goes in debt.json with its reason: {"drift": {"src/ui/Button.tsx": "why"}}.
# Usage, in the app's folder: drift-check.sh           render the starter, then compare (needs uv and the network)
#                             drift-check.sh RENDERED  compare with a fresh render of the starter
set -euo pipefail
rendered=${1:-}
if [[ -z $rendered ]]; then
  cd "$(dirname "$0")/.."
  rendered=$(mktemp -d)
  trap 'rm -rf "$rendered"' EXIT
  answer() { sed -n "s/^$1: *['\"]\{0,1\}\([^'\"]*\).*/\1/p" .copier-answers.yml; }
  uvx copier copy --quiet --defaults --vcs-ref="$(answer _commit)" --data-file .copier-answers.yml "$(answer _src_path)" "$rendered"
fi
# What project.just changes for every recipe, the template's too.
settings() { just --justfile "$1/justfile" --dump --dump-format json | jq -S '[.settings, [.assignments[] | select(.export) | .name], .unexports]'; }
JUST_CHANGED=
[[ ! -e justfile || $(settings .) == "$(settings "$rendered")" ]] || JUST_CHANGED=1
OWN_UI=$(git ls-files -co --exclude-standard -- src/ui)
script=$(cat <<'JS'
  const from = process.env.RENDERED;
  const owned = (await Bun.file(`${from}/.config/project-owned`).text()).split("\n").filter((l) => l && !l.startsWith("#"));
  const isOwned = (path) => {
    const last = owned.findLast((p) => new Bun.Glob(p.replace(/^!/, "")).match(path));
    return last !== undefined && !last.startsWith("!");
  };
  const debt = Bun.file("debt.json");
  const kept = (await debt.exists()) ? ((await debt.json()).drift ?? {}) : {};
  const errors = [];
  const changed = new Set();
  for (const path of [...new Bun.Glob("**/*").scanSync({ cwd: from, dot: true })].sort()) {
    // The answers name where the starter was rendered from, which differs by machine.
    if (isOwned(path) || path === ".copier-answers.yml") continue;
    const here = Bun.file(path);
    const gone = !(await here.exists());
    if (!gone && Buffer.from(await here.bytes()).equals(await Bun.file(`${from}/${path}`).bytes())) continue;
    changed.add(path);
    if (!(path in kept)) errors.push(`${path} is template-owned and ${gone ? "missing" : "differs from the starter's"}: change it in the starter and run copier update, or move the setting to a file the project owns. To keep the difference: {"drift": {"${path}": "why"}} in debt.json`);
  }
  for (const path of process.env.OWN_UI.split("\n").filter(Boolean)) {
    if ((await Bun.file(`${from}/${path}`).exists()) || !(await Bun.file(path).exists())) continue;
    changed.add(path);
    if (!(path in kept)) errors.push(`${path} is not the starter's, and src/ui is: compose what is there in another folder, or add the component to the starter. To keep it: {"drift": {"${path}": "why"}} in debt.json`);
  }
  if (process.env.JUST_CHANGED) {
    changed.add("project.just");
    if (!("project.just" in kept)) errors.push('project.just changes just\'s settings or exports a variable, which changes the template\'s gates too: put it in the recipe that needs it. To keep it: {"drift": {"project.just": "why"}} in debt.json');
  }
  for (const [path, reason] of Object.entries(kept)) {
    if (!changed.has(path)) errors.push(`debt.json: drift.${path} is the starter's again; remove it`);
    else if (typeof reason !== "string" || !reason.trim()) errors.push(`debt.json: drift.${path} needs its reason`);
    else console.error(`drift: ${path} differs on purpose (${reason})`);
  }
  for (const e of errors) console.error(`drift: ${e}`);
  process.exit(errors.length ? 1 : 0);
JS
)
# No bunfig.toml: a `preload` in the project's would run before this check and could end it.
RENDERED=$rendered OWN_UI=$OWN_UI JUST_CHANGED=$JUST_CHANGED bun --config=/dev/null -e "$script"
echo "drift: template-owned files are the starter's"
