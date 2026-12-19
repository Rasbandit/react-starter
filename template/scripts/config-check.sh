#!/usr/bin/env bash
# Project configs may add strictness, never remove it. Fails when:
# - tsconfig.json resolves any on/off option of .config/tsconfig.base.json to another value;
# - .oxlintrc.json does not extend the base and then oxlint-debt.json, or leaves off a rule the
#   base denies (at the top level or in an override);
# - oxlint-debt.json holds anything but per-file overrides that turn rules off (just debt).
set -euo pipefail
cd "$(dirname "$0")/.."
tsc -p tsconfig.json --showConfig > node_modules/.tsconfig.resolved.json
oxlint -c .config/oxlint.base.json --print-config > node_modules/.oxlint.base.json
oxlint --print-config > node_modules/.oxlint.resolved.json
script=$(cat <<'JS'
  const read = (f) => Bun.file(f).json();
  const errors = [];
  const tsBase = (await read(".config/tsconfig.base.json")).compilerOptions;
  const tsHave = (await read("node_modules/.tsconfig.resolved.json")).compilerOptions;
  for (const [key, want] of Object.entries(tsBase)) {
    if (typeof want === "boolean" && tsHave[key] !== want) {
      errors.push(`tsconfig.json: ${key} must stay ${want} (template base)`);
    }
  }
  const rc = await read(".oxlintrc.json");
  if (JSON.stringify(rc.extends) !== JSON.stringify(["./.config/oxlint.base.json", "./oxlint-debt.json"])) {
    errors.push('.oxlintrc.json: "extends" must be ["./.config/oxlint.base.json", "./oxlint-debt.json"]');
  }
  const level = (v) => (Array.isArray(v) ? v[0] : v);
  const on = (v) => ["deny", "error"].includes(level(v));
  const name = (r) => r.replace(/^eslint\//, "");
  const denied = Object.entries((await read("node_modules/.oxlint.base.json")).rules)
    .filter(([, v]) => on(v))
    .map(([r]) => r);
  const have = (await read("node_modules/.oxlint.resolved.json")).rules;
  for (const r of denied) {
    if (!on(have[r])) errors.push(`.oxlintrc.json: ${r} is denied by the template base; keep it on`);
  }
  for (const o of rc.overrides ?? []) {
    for (const [r, v] of Object.entries(o.rules ?? {})) {
      if (denied.includes(name(r)) && !on(v)) {
        errors.push(`.oxlintrc.json: override turns off ${r}, which the template base denies (debt goes in oxlint-debt.json)`);
      }
    }
  }
  const debt = await read("oxlint-debt.json");
  if (JSON.stringify(Object.keys(debt)) !== '["overrides"]') errors.push("oxlint-debt.json: only \"overrides\" allowed");
  for (const o of debt.overrides ?? []) {
    const files = o.files ?? [];
    const levels = Object.values(o.rules ?? {});
    if (!files.length || files.some((f) => /[*?[{]/.test(f)) || levels.some((v) => level(v) !== "off")) {
      errors.push(`oxlint-debt.json: each override lists exact files and turns rules "off": ${JSON.stringify(o)}`);
    }
  }
  for (const e of errors) console.error(`config-check: ${e}`);
  process.exit(errors.length ? 1 : 0);
JS
)
bun -e "$script"
