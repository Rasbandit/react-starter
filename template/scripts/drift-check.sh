#!/usr/bin/env bash
# Fails when a template-owned file differs from the starter's, so a gate cannot be softened in the project. CI
# (react-ci.yml) renders the starter at this app's _commit and runs that copy of this script, not the project's.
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
  for (const [path, reason] of Object.entries(kept)) {
    if (!changed.has(path)) errors.push(`debt.json: drift.${path} is the starter's again; remove it`);
    else if (typeof reason !== "string" || !reason.trim()) errors.push(`debt.json: drift.${path} needs its reason`);
    else console.error(`drift: ${path} differs on purpose (${reason})`);
  }
  for (const e of errors) console.error(`drift: ${e}`);
  process.exit(errors.length ? 1 : 0);
JS
)
RENDERED=$rendered bun -e "$script"
echo "drift: template-owned files are the starter's"
