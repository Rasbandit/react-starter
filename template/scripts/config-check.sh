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
#   Vitest run tests/ (the Playwright checks), shares a process between test files (isolate: false)
#   without the setup file that cleans up between them, leaves a page out of the build, or a
#   vitest.config.* replaces it;
# - a page the build makes is missing from tests/pages.ts (the browser checks would skip it);
# - `vite preview` sends no Content-Security-Policy, or one that allows inline or any-host scripts or styles: the
#   browser checks would pass an app that breaks behind a strict policy;
# - package.json runs Vitest under `bun --bun` (jsdom does not load there), or the app has a
#   client-side router and vite.config.ts keeps appType "mpa";
# - a debt list (oxlint-debt.json, .prettierignore, debt.json) names a file `origin/main` does not
#   have, a glob, or an entry it does not know: debt is for code that existed before, never new.
set -euo pipefail
cd "$(dirname "$0")/.."
# The lists go through files, not the environment: one variable holds at most 128 KiB on Linux, and
# an adopted app's file list is longer.
lists=node_modules/.config-check
mkdir -p "$lists"
git ls-files -co --exclude-standard > "$lists/files"
{ grep -E '(^|/)(vitest\.config\.[cm]?[jt]s|\.eslintignore|\.oxlintignore|\.oxlintrc\.jsonc?|oxlint\.config\.[cm]?[jt]s|\.stylelintrc(\.[a-z]+)?|\.stylelintignore|stylelint\.config\.[cm]?[jt]s)$' "$lists/files" | grep -vxE '\.oxlintrc\.json|stylelint\.config\.mjs' || true; } > "$lists/stray"
{ grep -E '\.([cm]?[jt]sx?|css)$' "$lists/files" | while read -r f; do [[ -f $f ]] && echo "$f"; done \
  | xargs -r grep -nE '(eslint|oxlint|stylelint)-disable|@ts-(ignore|nocheck|expect-error)' || true; } > "$lists/suppressed"
# Files on origin/main (paths relative to this folder); debt may only name these. None: no debt.
git ls-tree -r --name-only origin/main > "$lists/old" 2>/dev/null || : > "$lists/old"
# Tracked files that .gitignore matches: oxlint, oxfmt and knip skip them, so they skip every gate.
git ls-files -ci --exclude-standard > "$lists/hidden"
export LISTS=$lists
tsc -p tsconfig.json --showConfig > node_modules/.tsconfig.resolved.json
oxlint -c .config/oxlint.base.json --print-config > node_modules/.oxlint.base.json
oxlint --print-config > node_modules/.oxlint.resolved.json
script=$(cat <<'JS'
  const read = (f) => Bun.file(f).json();
  const list = async (name) => (await Bun.file(`${process.env.LISTS}/${name}`).text()).split("\n").filter(Boolean);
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
  for (const f of await list("stray")) {
    errors.push(`${f}: lint config lives in .oxlintrc.json and stylelint.config.mjs, test config in vite.config.ts; remove this file`);
  }
  // Changed-line coverage only sees files in the report, and Vitest lists an untested file only
  // when coverage.include matches it. An adopted app's vite.config.ts often has no include.
  let vite = (await import(`${process.cwd()}/vite.config.ts`)).default;
  if (typeof vite === "function") vite = await vite({ command: "serve", mode: "test" });
  const setup = [vite.test?.setupFiles ?? []].flat().map((f) => f.replace(/^\.\//, ""));
  if (vite.test?.isolate === false && !setup.includes(".config/vitest.setup.ts")) {
    errors.push('vite.config.ts: test.isolate false needs ".config/vitest.setup.ts" in test.setupFiles (it keeps one test file\'s state out of the next)');
  }
  const coverage = vite.test?.coverage ?? {};
  if (!(coverage.include ?? []).includes("src/**")) {
    errors.push('vite.config.ts: test.coverage.include must list "src/**" (just coverage-changed reads that report)');
  }
  // tests/ holds the Playwright checks; Vitest's default include would run them and fail. Tests
  // elsewhere (beside a dev mock server, say) are fine.
  const testInclude = vite.test?.include ?? [];
  const specs = ["tests/a11y.spec.ts", "tests/support/fit.ts", "tests/x.test.ts", "tests/x.test.tsx"];
  if (!testInclude.length || testInclude.some((g) => specs.some((f) => new Bun.Glob(g).match(f)))) {
    errors.push('vite.config.ts: test.include must leave out tests/ (["src/**/*.test.{ts,tsx}"]); tests/ is for just browser');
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
  for (const l of await list("suppressed")) {
    errors.push(`suppression comment (fix the code, or run 'just debt' for an existing app): ${l}`);
  }
  // The browser checks run against `vite preview`: with no policy there, they miss what a strict one breaks in production.
  const header = Object.entries(vite.preview?.headers ?? {}).find(([k]) => k.toLowerCase() === "content-security-policy");
  const directives = new Map(String(header?.[1] ?? "").split(";").map((d) => d.trim().split(/\s+/)).map(([k, ...v]) => [k, v]));
  for (const kind of ["script-src", "style-src"]) {
    const sources = directives.get(kind) ?? directives.get("default-src");
    if (!sources) errors.push(`vite.config.ts: preview.headers needs a Content-Security-Policy with default-src or ${kind}: the policy production sends`);
    else if (sources.some((s) => ["*", "http:", "https:", "'unsafe-inline'"].includes(s))) {
      errors.push(`vite.config.ts: the preview Content-Security-Policy leaves ${kind} open (${sources.join(" ")})`);
    }
  }
  const pkg = await read("package.json");
  for (const [name, cmd] of Object.entries(pkg.scripts ?? {})) {
    if (/\bbun\s+--bun\b/.test(cmd) && /\bvitest\b|\btest\b/.test(cmd)) {
      errors.push(`package.json: scripts.${name} runs Vitest under \`bun --bun\`, where jsdom does not load; drop --bun`);
    }
  }
  const deps = { ...pkg.dependencies, ...pkg.devDependencies };
  const router = ["react-router", "react-router-dom", "@tanstack/react-router", "wouter"].find((d) => d in deps);
  if (router && (vite.appType ?? "spa") === "mpa") {
    errors.push(`vite.config.ts: ${router} routes on the client, so appType must be "spa" (an unknown path serves index.html)`);
  }

  // Debt lists: exact files that origin/main already has, so a new file always gets every rule.
  const old = new Set(await list("old"));
  const glob = (f) => typeof f !== "string" || /[*?[{!]/.test(f) || f.endsWith("/");
  // oxfmt (.prettierignore), oxlint and stylelint match a path with no slash in every folder
  // (byName); ui-check and the browser checks match the exact path.
  const all = await list("files");
  const oldFile = (where, f, byName = true) => {
    if (glob(f)) errors.push(`${where}: lists exact files, not ${JSON.stringify(f)}`);
    else if (!old.has(f)) errors.push(`${where}: ${f} is not on origin/main; debt is only for files that existed before (fix new code)`);
    else if (byName && !f.includes("/")) {
      for (const other of all.filter((p) => p !== f && p.endsWith(`/${f}`))) {
        errors.push(`${where}: ${f} also covers ${other}; rename one of them or pay off this debt`);
      }
    }
  };
  for (const f of await list("hidden")) {
    errors.push(`${f} is tracked but .gitignore matches it, so lint, format and knip skip it; untrack it or narrow .gitignore`);
  }
  const debt = await read("oxlint-debt.json");
  if (JSON.stringify(Object.keys(debt)) !== '["overrides"]') errors.push("oxlint-debt.json: only \"overrides\" allowed");
  for (const o of debt.overrides ?? []) {
    const files = o.files ?? [];
    const levels = Object.values(o.rules ?? {});
    if (!files.length || files.some((f) => /[*?[{]/.test(f)) || levels.some((v) => level(v) !== "off")) {
      errors.push(`oxlint-debt.json: each override lists exact files and turns rules "off": ${JSON.stringify(o)}`);
    } else for (const f of files) oldFile("oxlint-debt.json", f);
  }
  const ignore = Bun.file(".prettierignore");
  if (await ignore.exists()) {
    for (const l of (await ignore.text()).split("\n").map((x) => x.trim())) {
      if (l && !l.startsWith("#")) oldFile(".prettierignore (format debt)", l);
    }
  }
  const extra = Bun.file("debt.json");
  const more = (await extra.exists()) ? await extra.json() : {};
  const known = { stylelint: 1, ui: 1, pages: 1, audit: 1 };
  for (const k of Object.keys(more)) if (!known[k]) errors.push(`debt.json: unknown key ${k} (stylelint, ui, pages, audit)`);
  const lists = (where, obj, keys, byName = true) => {
    for (const [k, files] of Object.entries(obj ?? {})) {
      if (keys && !keys.includes(k)) errors.push(`debt.json: ${where}.${k} is not one of ${keys.join(", ")}`);
      else if (!Array.isArray(files) || !files.length) errors.push(`debt.json: ${where}.${k} must be a non-empty list of files`);
      else for (const f of files) oldFile(`debt.json ${where}.${k}`, f, byName);
    }
  };
  lists("stylelint", more.stylelint);
  lists("ui", more.ui, ["stylesheets", "imports", "colors", "elements"], false);
  // A page with browser debt: its HTML file must be on origin/main too ("/" is index.html).
  const pageKeys = { fit: "boolean", links: "boolean", axe: "list", html: "list", lighthouse: "list" };
  for (const [path, d] of Object.entries(more.pages ?? {})) {
    if (!listed.has(path)) errors.push(`debt.json: pages.${path} is not in tests/pages.ts`);
    const html = `${path.slice(1)}${path.endsWith("/") ? "index.html" : ""}`;
    oldFile(`debt.json pages.${path}`, html, false);
    for (const [k, v] of Object.entries(d)) {
      const ok = pageKeys[k] === "boolean" ? v === true : pageKeys[k] === "list" && Array.isArray(v) && v.length && v.every((x) => typeof x === "string" && x);
      if (!ok) errors.push(`debt.json: pages.${path}.${k}: use fit/links: true, or axe/html/lighthouse: [rule ids]`);
    }
  }
  for (const [id, a] of Object.entries(more.audit ?? {})) {
    if (!/^GHSA(-[0-9a-z]{4}){3}$/.test(id)) errors.push(`debt.json: audit.${id} is not a GHSA id`);
    if (!a?.reason?.trim() || !a?.issue?.trim()) errors.push(`debt.json: audit.${id} needs a "reason" and the "issue" that tracks the fix`);
  }
  for (const e of errors) console.error(`config-check: ${e}`);
  process.exit(errors.length ? 1 : 0);
JS
)
bun -e "$script"
