#!/usr/bin/env bash
# Project configs may add strictness, never remove it. Fails when:
# - tsconfig.json resolves any on/off option of .config/tsconfig.base.json to another value;
# - .oxlintrc.json does not extend the base and then oxlint-debt.json, leaves off a rule the base
#   denies or changes its options (at the top level or in an override), or ignores files;
# - another lint config or ignore file exists (a nested .oxlintrc.json, .eslintignore, a
#   .stylelintrc, a second stylelint.config.*, ...);
# - a source file holds a suppression comment (oxlint-disable, eslint-disable, @ts-ignore,
#   stylelint-disable, ...);
# - oxlint-debt.json holds anything but per-file overrides that turn rules off (just debt);
# - vite.config.ts leaves src/** out of the coverage report (changed-line coverage reads it), lets
#   Vitest run tests/ (the Playwright checks), leaves a page out of the build, or a vitest.config.*
#   replaces it;
# - a page the build makes is missing from tests/pages.ts (the browser checks would skip it).
set -euo pipefail
cd "$(dirname "$0")/.."
files=$(git ls-files -co --exclude-standard)
STRAY=$(grep -E '(^|/)(vitest\.config\.[cm]?[jt]s|\.eslintignore|\.oxlintignore|\.oxlintrc\.jsonc?|oxlint\.config\.[cm]?[jt]s|\.stylelintrc(\.[a-z]+)?|\.stylelintignore|stylelint\.config\.[cm]?[jt]s)$' <<<"$files" | grep -vxE '\.oxlintrc\.json|stylelint\.config\.mjs' || true)
SUPPRESSED=$(grep -E '\.([cm]?[jt]sx?|css)$' <<<"$files" | while read -r f; do [[ -f $f ]] && echo "$f"; done \
  | xargs -r grep -nE '(eslint|oxlint|stylelint)-disable|@ts-(ignore|nocheck|expect-error)' || true)
export STRAY SUPPRESSED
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
  const options = (v) => JSON.stringify(Array.isArray(v) ? v.slice(1) : []);
  const name = (r) => r.replace(/^eslint\//, "");
  const baseRules = (await read("node_modules/.oxlint.base.json")).rules;
  const denied = Object.entries(baseRules)
    .filter(([, v]) => on(v))
    .map(([r]) => r);
  // A rule the base configures with options (complexity 12) keeps them: ["error", 500] is off.
  const loosened = (r, v) => Array.isArray(baseRules[r]) && options(v) !== options(baseRules[r]);
  const resolved = await read("node_modules/.oxlint.resolved.json");
  const have = resolved.rules;
  for (const r of denied) {
    if (!on(have[r])) errors.push(`.oxlintrc.json: ${r} is denied by the template base; keep it on`);
    else if (loosened(r, have[r])) errors.push(`.oxlintrc.json: ${r} must keep the template base's options ${options(baseRules[r])}`);
  }
  for (const o of rc.overrides ?? []) {
    for (const [r, v] of Object.entries(o.rules ?? {})) {
      if (denied.includes(name(r)) && (!on(v) || loosened(name(r), v))) {
        errors.push(`.oxlintrc.json: override turns off or loosens ${r}, which the template base denies (debt goes in oxlint-debt.json)`);
      }
    }
  }
  if ((resolved.ignorePatterns ?? []).length) {
    errors.push(".oxlintrc.json: ignorePatterns hides files from lint; put generated files in .gitignore");
  }
  for (const f of process.env.STRAY.split("\n").filter(Boolean)) {
    errors.push(`${f}: lint config lives in .oxlintrc.json and stylelint.config.mjs, test config in vite.config.ts; remove this file`);
  }
  // Changed-line coverage only sees files in the report, and Vitest lists an untested file only
  // when coverage.include matches it. An adopted app's vite.config.ts often has no include.
  let vite = (await import(`${process.cwd()}/vite.config.ts`)).default;
  if (typeof vite === "function") vite = await vite({ command: "serve", mode: "test" });
  const coverage = vite.test?.coverage ?? {};
  if (!(coverage.include ?? []).includes("src/**")) {
    errors.push('vite.config.ts: test.coverage.include must list "src/**" (just coverage-changed reads that report)');
  }
  // tests/ holds the Playwright checks; Vitest's default include would run them and fail.
  const testInclude = vite.test?.include ?? [];
  if (!testInclude.length || testInclude.some((g) => !g.startsWith("src/"))) {
    errors.push('vite.config.ts: test.include must list only src/ files (["src/**/*.test.{ts,tsx}"]); tests/ is for just browser');
  }
  // Every page is built, so the browser checks (tests/pages.ts) find it: the gallery at least.
  const input = vite.build?.rolldownOptions?.input ?? vite.build?.rollupOptions?.input ?? [];
  const pages = typeof input === "string" ? [input] : Object.values(input);
  for (const page of ["index.html", "gallery.html"]) {
    if (!pages.includes(page)) errors.push(`vite.config.ts: build.rolldownOptions.input must list ${page}`);
  }
  // A built page missing from tests/pages.ts would skip every browser check (fit, axe, html, links).
  const listed = new Set((await import(`${process.cwd()}/tests/pages.ts`)).PAGES.map((p) => p.path));
  for (const page of pages.filter((p) => typeof p === "string" && p.endsWith(".html"))) {
    const path = `/${page}`.replace(/index\.html$/, "");
    if (!listed.has(path)) errors.push(`tests/pages.ts: add ${path} (built from ${page}); the browser checks skip it`);
  }
  for (const f of coverage.exclude ?? []) {
    if (/[*?[{]/.test(f)) errors.push(`vite.config.ts: test.coverage.exclude lists exact files (entry points), not ${f}`);
  }
  for (const l of process.env.SUPPRESSED.split("\n").filter(Boolean)) {
    errors.push(`suppression comment (fix the code, or run 'just debt' for an existing app): ${l}`);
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
