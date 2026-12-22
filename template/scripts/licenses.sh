#!/usr/bin/env bash
# Licenses of the packages the app ships: package.json's "dependencies" and all they pull in (tools are not shipped).
# Fails on a license that is not in .config/licenses.json, which lists ones that only ask for a notice. A package under
# another license, or with none in its package.json, needs its reason in debt.json: {"licenses": {"name": "why"}}.
# Usage: licenses.sh                 check
#        licenses.sh --notices FILE  write each package's license text to FILE (`just build` puts it beside the app)
set -euo pipefail
cd "$(dirname "$0")/.."
script=$(cat <<'JS'
  import { existsSync, readdirSync, realpathSync } from "node:fs";
  import { dirname, join } from "node:path";
  const json = (f) => Bun.file(f).json();
  const found = new Map();
  // A package's own node_modules first, then each folder above it, as an import resolves.
  const locate = (name, from) => {
    for (let at = from; ; at = dirname(at)) {
      const dir = join(at, "node_modules", name);
      if (existsSync(join(dir, "package.json"))) return realpathSync(dir);
      if (at === dirname(at)) return undefined;
    }
  };
  const visit = async (deps, from) => {
    for (const name of Object.keys(deps ?? {})) {
      const dir = locate(name, from);
      if (!dir || found.has(dir)) continue; // an optional package for another system is not installed
      const pkg = await json(join(dir, "package.json"));
      found.set(dir, pkg);
      await visit({ ...pkg.dependencies, ...pkg.optionalDependencies, ...pkg.peerDependencies }, dir);
    }
  };
  await visit((await json("package.json")).dependencies, process.cwd());
  const packages = [...found].map(([dir, pkg]) => ({ dir, name: pkg.name, version: pkg.version, license: pkg.license?.type ?? pkg.license ?? "none stated" }));
  packages.sort((a, b) => a.name.localeCompare(b.name) || a.version.localeCompare(b.version));

  const out = process.env.NOTICES;
  if (out) {
    const parts = [];
    for (const { dir, name, version, license } of packages) {
      const files = readdirSync(dir).filter((f) => /^(licen[sc]e|copying|notice)/i.test(f)).sort();
      const texts = await Promise.all(files.map(async (f) => (await Bun.file(join(dir, f)).text()).trim()));
      parts.push([`${name} ${version} (${license})`, ...texts].join("\n\n"));
    }
    await Bun.write(out, `This app contains these packages.\n\n${parts.join(`\n\n${"-".repeat(80)}\n\n`)}\n`);
    process.exit(0);
  }

  const allowed = new Set(await json(".config/licenses.json"));
  const kept = (await json("debt.json")).licenses ?? {};
  // SPDX: any side of an OR will do, every side of an AND must.
  const plain = (text) => text.split(/\s+OR\s+/).some((side) => side.split(/\s+AND\s+/).every((id) => id.trim() === "yes" || allowed.has(id.trim())));
  const isAllowed = (license) => {
    const inner = license.replace(/\(([^()]*)\)/, (_, text) => (plain(text) ? "yes" : "no"));
    return inner === license ? plain(license) : isAllowed(inner);
  };
  const errors = [];
  for (const { name, version, license } of packages) {
    if (isAllowed(license)) continue;
    if (!(name in kept)) errors.push(`${name} ${version}: ${license} is not in .config/licenses.json; use another package, or give the reason in debt.json: {"licenses": {"${name}": "why"}}`);
    else console.error(`licenses: ${name} (${license}) accepted: ${kept[name]}`);
  }
  for (const [name, why] of Object.entries(kept)) {
    if (typeof why !== "string" || !why.trim()) errors.push(`debt.json: licenses.${name} needs its reason`);
    if (!packages.some((p) => p.name === name && !isAllowed(p.license))) errors.push(`debt.json: licenses.${name} is not needed any more; remove it`);
  }
  for (const e of errors) console.error(`licenses: ${e}`);
  process.exit(errors.length ? 1 : 0);
JS
)
notices=
if [[ ${1:-} == --notices ]]; then notices=${2:?usage: licenses.sh --notices FILE}; fi
NOTICES=$notices bun -e "$script"
