#!/usr/bin/env bash
# Project configs may add strictness, never remove it. Fails when:
# - tsconfig.json resolves any on/off option of .config/tsconfig.base.json to another value;
# - .oxlintrc.json does not extend the base and then oxlint-debt.json, leaves off a rule the base
#   denies or changes its options (at the top level or in an override), or ignores files;
# - another lint config or ignore file exists (a nested .oxlintrc.json, .eslintignore, a
#   .stylelintrc, a second stylelint.config.*, a vite.config.js, which Vite reads first, ...), or package.json holds one;
# - a source file holds a suppression comment (oxlint-disable, eslint-disable, @ts-ignore,
#   stylelint-disable, coverage and copy-paste ignores, html-validate-disable, prettier-ignore, ...);
# - docs/shared-modules.md names a module that does not exist, or leaves out one that .oxlintrc.json excuses from a
#   no-restricted-* ban: agents read that table to know where such code goes;
# - oxlint-debt.json holds anything but per-file overrides that turn rules off (just debt);
# - vite.config.ts leaves src/** out of the coverage report (changed-line coverage reads it), lets
#   Vitest run tests/ (the Playwright checks), shares a process between test files (isolate: false)
#   without the setup file that cleans up between them, leaves a page out of the build, or a
#   vitest.config.* replaces it;
# - a page the build makes is missing from tests/pages.ts (the browser checks would skip it);
# - `vite preview` sends no Content-Security-Policy, or one that allows inline or any-host scripts or styles: the
#   browser checks would pass an app that breaks behind a strict policy;
# - a route of src/routes.ts has no page in tests/pages.ts, or router code spells a path that belongs in src/routes.ts;
# - bunfig.toml installs releases younger than 3 days (minimumReleaseAge), or preloads a file into every check;
# - package.json runs Vitest under `bun --bun` (jsdom does not load there), or the app has a
#   client-side router and vite.config.ts keeps appType "mpa";
# - a budget of .size-limit.json or .config/lighthouserc.json is looser than on origin/main (where this branch left it), or gone, and debt.json's
#   "limits" does not give the new value and why;
# - a debt list (oxlint-debt.json, .prettierignore, debt.json) names a file `origin/main` does not
#   have, a glob, or an entry it does not know: debt is for code that existed before, never new.
set -euo pipefail
cd "$(dirname "$0")/.."
# The lists go through files, not the environment: one variable holds at most 128 KiB on Linux, and
# an adopted app's file list is longer.
lists=node_modules/.config-check
mkdir -p "$lists"
git ls-files -co --exclude-standard > "$lists/files"
{ grep -E '(^|/)(vitest\.config\.[cm]?[jt]s|\.eslintignore|\.oxlintignore|\.oxlintrc\.jsonc?|oxlint\.config\.[cm]?[jt]s|\.stylelintrc(\.[a-z]+)?|\.stylelintignore|stylelint\.config\.[cm]?[jt]s|\.oxfmtrc\.jsonc?|oxfmt\.config\.[cm]?[jt]s)$|^(vite\.config\.([cm]?js|[cm]ts)|\.?knip\.(jsonc?|[jt]s)|knip\.config\.js|\.size-limit(\.[cm]?[jt]s)?)$' "$lists/files" | grep -vxE '\.oxlintrc\.json|stylelint\.config\.mjs|\.oxfmtrc\.json' || true; } > "$lists/stray"
{ grep -E '\.([cm]?[jt]sx?|css|html)$' "$lists/files" | while read -r f; do [[ -f $f ]] && echo "$f"; done \
  | xargs -r grep -nE '(eslint|oxlint|stylelint)-disable|@ts-(ignore|nocheck|expect-error)|(v8|c8|istanbul|node:coverage) (ignore|disable)|jscpd:ignore|html-validate-(disable|ignore)|(prettier|oxfmt)-ignore|^\s*(/\*\*|\*).*\s@(public|beta|alias)\b' || true; } > "$lists/suppressed"
# Files on origin/main (paths relative to this folder); debt may only name these. None: no debt.
git ls-tree -r --name-only origin/main > "$lists/old" 2>/dev/null || : > "$lists/old"
git show origin/main:./src/routes.ts > "$lists/routes" 2>/dev/null || : > "$lists/routes"
git show origin/main:./src/styles/tokens.css > "$lists/tokens" 2>/dev/null || : > "$lists/tokens"
# Budgets as they were where this branch left main: one main tightened since is not looser here.
base=$(git merge-base origin/main HEAD 2>/dev/null || echo origin/main)
for budgets in .size-limit.json .config/lighthouserc.json; do
  git show "$base:./$budgets" > "$lists/old-$(basename "$budgets")" 2>/dev/null || rm -f "$lists/old-$(basename "$budgets")"
done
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
  // By the name without its plugin: oxlint takes no-explicit-any and @typescript-eslint/no-explicit-any for typescript's.
  const bare = (r) => r.split("/").at(-1);
  for (const o of rc.overrides ?? []) {
    for (const [r, v] of Object.entries(o.rules ?? {})) {
      const same = denied.filter((d) => bare(d) === bare(r));
      if (same.length && (!on(v) || same.every((d) => loosened(d, v)))) {
        errors.push(`.oxlintrc.json: override turns off or loosens ${r}, which the template base denies (debt goes in oxlint-debt.json)`);
      }
    }
  }
  if ((resolved.ignorePatterns ?? []).length) {
    errors.push(".oxlintrc.json: ignorePatterns hides files from lint; put generated files in .gitignore");
  }
  for (const f of await list("stray")) {
    errors.push(`${f}: lint config lives in .oxlintrc.json and stylelint.config.mjs, test config in vite.config.ts, the others in the template's own files; remove this file`);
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
  // Each route of the app (src/routes.ts) has a page the browser checks open. A page counts for the most exact route that
  // matches it, so /orders/new does not stand in for /orders/:id.
  const { ROUTES: routes } = await import(`${process.cwd()}/src/routes.ts`);
  const parts = (path) => path.split(/[?#]/)[0].split("/").filter(Boolean);
  const isParam = (part) => /^[:$]/.test(part);
  const matches = (route, path) => {
    const [r, p] = [parts(route), parts(path)];
    return r.length === p.length && r.every((part, i) => isParam(part) || part === p[i]);
  };
  const exact = (route) => parts(route).filter((part) => !isParam(part)).length;
  const routeOf = (path) => routes.filter((r) => matches(r, path)).sort((a, b) => exact(b) - exact(a))[0];
  const visited = new Set([...listed].map((path) => routeOf(path)));
  for (const path of listed) {
    if (parts(path).some(isParam)) errors.push(`tests/pages.ts: ${path} needs an example address (DETAILS: { "${path}": { path: "/..." } })`);
  }
  for (const route of routes) {
    if (!visited.has(route)) errors.push(`tests/pages.ts: route ${route} (src/routes.ts) has no page; the browser checks skip it`);
  }
  for (const f of (await list("files")).filter((p) => /^src\/.*\.[jt]sx?$/.test(p) && !/\.test\./.test(p) && p !== "src/routes.ts")) {
    const file = Bun.file(f);
    const text = (await file.exists()) ? await file.text() : "";
    if (!/from ["'](react-router|react-router-dom|wouter)["']/.test(text)) continue;
    for (const [, a, b] of text.matchAll(/<Route\b[^>]*?\bpath=\{?["'`]([^"'`]+)|\bpath:\s*["'`]([^"'`]+)/g)) {
      if ((a ?? b) !== "*") errors.push(`${f}: route path "${a ?? b}" is spelled here; list it in src/routes.ts and take it from there (the browser checks read that list)`);
    }
  }
  const table = await Bun.file("docs/shared-modules.md").text();
  const rows = [...table.matchAll(/`(src\/[\w./-]+)`/g)].map(([, p]) => p);
  const files = await list("files");
  for (const p of rows) {
    if (!files.some((f) => f === p || f.startsWith(p.endsWith("/") ? p : `${p}/`))) {
      errors.push(`docs/shared-modules.md names ${p}, which does not exist`);
    }
  }
  for (const o of (await read(".oxlintrc.json")).overrides ?? []) {
    if (!Object.entries(o.rules ?? {}).some(([k, v]) => /no-restricted-/.test(k) && [v].flat()[0] === "off")) continue;
    for (const f of (o.files ?? []).filter((p) => /^src\/[^*]+$/.test(p) && !/\.test\./.test(p))) {
      if (!rows.includes(f)) errors.push(`docs/shared-modules.md needs a row for ${f}: .oxlintrc.json lets only that file do what it bans elsewhere`);
    }
  }
  for (const f of coverage.exclude ?? []) {
    if (/[*?[{]/.test(f)) errors.push(`vite.config.ts: test.coverage.exclude lists exact files (entry points), not ${f}`);
  }
  for (const l of await list("suppressed")) {
    errors.push(`suppression comment (fix the code, or run 'just debt' for an existing app): ${l}`);
  }
  // The browser checks run against `vite preview`: with no policy there, they miss what a strict one breaks in production.
  const header = Object.entries(vite.preview?.headers ?? {}).find(([k]) => k.toLowerCase() === "content-security-policy");
  // As a browser reads it: any case, and the first of two directives with one name counts.
  const directives = new Map(String(header?.[1] ?? "").toLowerCase().split(";").reverse().map((d) => d.trim().split(/\s+/)).map(([k, ...v]) => [k, v]));
  // Any host, or a whole scheme (data: is inline by another name).
  const isOpen = (s) => s === "'unsafe-inline'" || /^[a-z][a-z0-9+.-]*:$/.test(s) || /^([a-z]+:\/\/)?\*(:|\/|$)/.test(s);
  for (const kind of ["script-src", "script-src-elem", "script-src-attr", "style-src", "style-src-elem", "style-src-attr"]) {
    const sources = directives.get(kind) ?? (/-(elem|attr)$/.test(kind) ? [] : directives.get("default-src"));
    if (!sources) errors.push(`vite.config.ts: preview.headers needs a Content-Security-Policy with default-src or ${kind}: the policy production sends`);
    else if (sources.some(isOpen)) {
      errors.push(`vite.config.ts: the preview Content-Security-Policy leaves ${kind} open (${sources.join(" ")})`);
    }
  }
  const pkg = await read("package.json");
  for (const [name, cmd] of Object.entries(pkg.scripts ?? {})) {
    if (/\bbun\s+--bun\b/.test(cmd) && /\bvitest\b|\btest\b/.test(cmd)) {
      errors.push(`package.json: scripts.${name} runs Vitest under \`bun --bun\`, where jsdom does not load; drop --bun`);
    }
  }
  for (const key of ["knip", "oxlint", "size-limit", "stylelint"]) {
    if (key in pkg) errors.push(`package.json: "${key}" replaces the tool's own config file; remove it`);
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
  // Budgets: { name: { shown, looser(than) } }, compared with origin/main's.
  const units = { b: 1, kb: 1e3, mb: 1e6, kib: 1024, mib: 1048576 };
  const bytes = (text) => {
    const [, n, unit] = /^([\d.]+)\s*([a-z]*)$/i.exec(String(text)) ?? [];
    return Number(n) * (units[(unit || "b").toLowerCase()] ?? NaN);
  };
  const budgets = async (sizes, lighthouse) => {
    const all = new Map();
    const read = async (f) => ((await Bun.file(f).exists()) ? await Bun.file(f).json() : undefined);
    for (const s of (await read(sizes)) ?? []) {
      const how = JSON.stringify({ ...s, name: undefined, limit: undefined });
      all.set(s.name, { shown: s.limit, how, looser: (now) => !(bytes(now.shown) <= bytes(s.limit)) || now.how !== how });
    }
    for (const [id, a] of Object.entries((await read(lighthouse))?.ci.assert.assertions ?? {})) {
      const [level, want = {}] = [a].flat();
      all.set(id, {
        shown: want.maxNumericValue ?? want.minScore ?? level,
        level,
        want,
        looser: (now) =>
          now.level !== level || (want.minScore ?? 0) > (now.want.minScore ?? 0) || (want.maxNumericValue ?? Infinity) < (now.want.maxNumericValue ?? Infinity),
      });
    }
    return all;
  };
  const allowed = (await Bun.file("debt.json").exists()) ? ((await read("debt.json")).limits ?? {}) : {};
  const now = await budgets(".size-limit.json", ".config/lighthouserc.json");
  const before = await budgets(`${process.env.LISTS}/old-.size-limit.json`, `${process.env.LISTS}/old-lighthouserc.json`);
  for (const [name, was] of before) {
    const is = now.get(name);
    if (is && !was.looser(is)) continue;
    const shown = is?.shown ?? "none";
    if (allowed[name]?.limit !== shown || !allowed[name]?.reason?.trim()) {
      errors.push(`the budget "${name}" is looser than on origin/main (${was.shown} -> ${shown}): make the app smaller or faster, or give the reason in debt.json: {"limits": {"${name}": {"limit": ${JSON.stringify(shown)}, "reason": "why"}}}`);
    }
  }
  const { install = {}, preload } = Bun.TOML.parse(await Bun.file("bunfig.toml").text());
  if (preload !== undefined) errors.push("bunfig.toml: preload runs before every check of these scripts and could end it; import the file where it is needed");
  if (!(install.minimumReleaseAge >= 259200)) errors.push("bunfig.toml: [install] minimumReleaseAge must be at least 259200 (3 days, in seconds)");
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
  const known = { stylelint: 1, ui: 1, pages: 1, audit: 1, drift: 1, limits: 1, theme: 1, licenses: 1 };
  for (const k of Object.keys(more)) if (!known[k]) errors.push(`debt.json: unknown key ${k} (stylelint, ui, pages, audit, drift, limits, theme, licenses)`);
  const lists = (where, obj, keys, byName = true) => {
    for (const [k, files] of Object.entries(obj ?? {})) {
      if (keys && !keys.includes(k)) errors.push(`debt.json: ${where}.${k} is not one of ${keys.join(", ")}`);
      else if (!Array.isArray(files) || !files.length) errors.push(`debt.json: ${where}.${k} must be a non-empty list of files`);
      else for (const f of files) oldFile(`debt.json ${where}.${k}`, f, byName);
    }
  };
  // scripts/theme-check.sh reads it. A new app has both themes from the start.
  if ("theme" in more && !old.has("src/styles/tokens.css")) errors.push("debt.json: theme is only for an app that origin/main already has; a new one has both themes");
  else if ("theme" in more && (await Bun.file(`${process.env.LISTS}/tokens`).text()).includes("light-dark(")) errors.push("debt.json: origin/main has both themes; an app does not go back to one");
  lists("stylelint", more.stylelint);
  lists("ui", more.ui, ["stylesheets", "imports", "colors", "elements"], false);
  // A page with browser debt: its HTML file must be on origin/main too ("/" is index.html).
  const oldRoutes = await Bun.file(`${process.env.LISTS}/routes`).text();
  const pageKeys = { fit: "boolean", links: "boolean", axe: "list", html: "list", lighthouse: "list" };
  for (const [path, d] of Object.entries(more.pages ?? {})) {
    if (!listed.has(path)) errors.push(`debt.json: pages.${path} is not in tests/pages.ts`);
    // A client-side route has no file of its own: origin/main's src/routes.ts must list it, if it has that list.
    const route = path === "/" ? undefined : routeOf(path);
    const html = `${path.slice(1)}${path.endsWith("/") ? "index.html" : ""}`;
    if (route === undefined) oldFile(`debt.json pages.${path}`, html, false);
    else if (old.has("src/routes.ts") && !oldRoutes.includes(`"${route}"`)) {
      errors.push(`debt.json pages.${path}: route ${route} is not on origin/main; debt is only for pages that existed before (fix new code)`);
    }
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
# Not the project's bunfig.toml: its preload would run first.
bun --config=/dev/null -e "$script"
