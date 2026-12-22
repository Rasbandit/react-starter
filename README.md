# react-starter

A copier template for strict React apps (Vite, React 19, TypeScript 7) where AI agents reuse shared modules and a shared UI kit instead of copying code. It renders into a repo of its own or into a subfolder of a monorepo (for example `web/` beside a Rust server).

New app: `uvx copier copy gh:Rasbandit/react-starter <dir>`, then `git init && just setup`, then run the `project-kickoff` skill in Claude Code.
In a monorepo: `uvx copier copy -d repo_subdir=web gh:Rasbandit/react-starter web`; then `just wire` in `web/` adds the root files that wire it in (lefthook, a CI workflow, Dependabot, Claude Code settings) and `just wiring` checks them.
Update an app: `uvx copier update` inside it, then `just setup && just check` (`just setup` also adds project files a newer template needs, from `.config/seeds/`; see the CHANGELOG for upgrade steps).
Needs: bun, Node 22.12+, just, uv, gitleaks, jq, Google Chrome (browser checks and Lighthouse).
Required checks on a new GitHub repo: after the first CI run, `scripts/require-checks.sh OWNER/REPO` (it refuses a repo older than a week or one that already has a ruleset or branch protection; `--dry-run` prints the ruleset). GitHub's free plan has no merge rules for private repos; there the script says so, and whoever merges must look at the checks.

## Gates
`just check` runs all of these except secrets, audit, drift and commit subjects; `./check.sh` here proves each one rejects a bad example.

| Gate | Tool | Recipe |
|---|---|---|
| Format | oxfmt (`.oxfmtrc.json`), on commit | `just fmt-check` |
| Strict TypeScript (`strict`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`, ...) | tsc 7 (`.config/tsconfig.base.json`) | `just typecheck` |
| Strict lints with type information, warnings as errors, shared-module bans | oxlint + tsgolint (`.config/oxlint.base.json`, `.oxlintrc.json`) | `just lint` |
| No request per item in a loop or `map`, no lone `Stack` or `Row` inside another, no test ids | oxlint (`.config/oxlint-plugin.ts`) | `just lint` |
| Tests | Vitest, Testing Library, jsdom | `just test` |
| Changed-line coverage: 90% of lines changed since `origin/main` ran in a test | `scripts/coverage-changed.sh` on Vitest's lcov | `just coverage-changed` |
| Unused files, exports, types, dependencies | knip | `just unused` |
| Copy-paste: a copy that `origin/main` lacks fails | jscpd | `just dup` |
| Project configs do not turn off or loosen what the template's bases turn on; no other tool config (a second file, a `package.json` key, a preload) or ignore file; no suppression comments (lint, types, coverage, copies, HTML, format); `docs/shared-modules.md` names the modules that exist | `scripts/config-check.sh` | `just config-check` |
| The template's tools are in `package.json` at the template's versions | `scripts/deps.sh` (`.config/dev-deps.json`) | `just deps-check` / `just deps` |
| Template-owned files are the starter's, less a reasoned list, with nothing added to `src/ui` and no just setting changed by `project.just`; no budget is looser than on `origin/main` without a reason | `scripts/drift-check.sh`, in CI; `scripts/config-check.sh` | `just drift` / `just config-check` |
| Shipped packages have licenses from a list, less reasoned exceptions; the build writes their notices | `scripts/licenses.sh` (`.config/licenses.json`) | `just licenses` |
| Something runs the gates: git hooks installed, CI pinned to the commit the app came from, and in a monorepo the root's lefthook, Dependabot and Claude Code settings | `scripts/wiring-check.sh` | `just wiring` / `just wire` |
| No one-off UI: raw `div`, `span`, `p`, headings, `a`, `button`, form elements, `className` and `style` are errors outside `src/ui` | oxlint (`react/forbid-*` in `.config/oxlint.base.json`) | `just lint` |
| CSS reads tokens only (no literal colors, sizes, spacing, fonts, radius, shadows, layers), OKLCH, reduced motion, focus styles, no bare element or class selectors | stylelint (`stylelint.config.mjs`) | `just lint-css` |
| A light and a dark theme that follow the system: every color token is a pair, `light-dark(light, dark)`, and the pages declare both; contrast is checked in both, hovered and disabled controls, outlines and the focus ring included | `scripts/theme-check.sh`, Playwright | `just config-check` / `just browser` |
| UI kit rules: ui-sdk and stylesheets only in `src/ui`, every component in the gallery, no literal colors in code | `scripts/ui-check.sh` | `just ui-check` |
| Bundle size budget (JS and CSS, brotli) | size-limit (`.size-limit.json`) | `just size` |
| Section fit at 9 screen sizes, axe at WCAG 2.2 AAA (dialogs and suggestion lists open too), rendered HTML (html-validate), same-site links and fragments, console errors | Playwright in Chrome (`tests/`, pages in `tests/pages.ts`) | `just browser` |
| Every route in `src/routes.ts` has a page the browser checks open, and router code takes its paths from there | `scripts/config-check.sh` | `just config-check` |
| Performance budgets: Lighthouse scores, largest paint, layout shift, blocking time, page and script weight | Lighthouse CI (`.config/lighthouserc.json`) | `just lighthouse` |
| Known vulnerabilities (high and critical), less a reasoned list | `bun audit` (`scripts/audit.sh`), in CI | `just audit` |
| Secrets | gitleaks, on commit and in CI | lefthook / `just secrets` |
| Commit subject: conventional, at most 50 chars | `scripts/commit-msg.sh`, on commit and in CI | `just commits BASE HEAD` |

Why these tools: the official Vite React template (create-vite 9) ships oxlint and TypeScript 7. typescript-eslint does not support TypeScript 7 (its peer range stops below 6.1), so type-aware rules come from oxlint's tsgolint backend, which is built on TypeScript 7. oxfmt is the oxc formatter that pairs with it.

CI: each app calls `.github/workflows/react-ci.yml` here, pinned to the starter commit it was rendered from (parallel jobs: `check` for the source, the tests and the audit, `browser`, `lighthouse`, `commits` and `secrets`; runners from repository variables, below); a monorepo job passes `working-directory`. Third-party actions are pinned to commit SHAs.
Claude Code: SessionStart prints `docs/shared-modules.md` and the UI components; PreToolUse blocks UI edits until `docs/brief.md` and `docs/taste.md` are written; PostToolUse formats the file just written; Stop type-checks, lints (oxlint, stylelint) and runs ui-check on the files changed since the merge base with `origin/main`. `.mcp.json` adds the Chrome DevTools MCP for the visual and performance skills; `just setup` installs the ui-sdk skill from the installed package. Hook bypasses (`--no-verify`, `LEFTHOOK=0`) are denied; template-owned files ask before an edit.

## CI runners
Three repository variables (Settings, Secrets and variables, Actions, Variables; `just setup-repo` sets the first two) say where the jobs run. Each holds runner labels as JSON, such as `["self-hosted","heavy"]`, or `ubuntu-latest`.

| Variable | Jobs | When it is not set |
|---|---|---|
| `RUNNER_HEAVY` | `check`, `browser` | public repo: `ubuntu-latest`; private repo: the run fails before a machine starts, with an error that names the variables, because GitHub's machines cost money there |
| `RUNNER_LIGHT` | `commits`, `secrets` | the same |
| `RUNNER_LIGHTHOUSE` | `lighthouse` | the runner of `RUNNER_HEAVY` |

Lighthouse times the page, so any other work on the same machine changes its result: runners that share a machine are not alone, even with one job each. Point `RUNNER_LIGHTHOUSE` at a machine that runs one job at a time. When only timings fail on a slow or shared machine, `scripts/lighthouse.sh` measures once more, then fails with "machine busy" instead of reporting a regression; budgets that do not depend on speed (weight, layout shift, accessibility) always count. A pull request from a fork runs on `ubuntu-latest`.

## Who owns what
`copier update` merges template changes into template-owned files and never touches project-owned ones, not even to recreate one the project deleted (`_skip_if_exists` and `_exclude` in `copier.yml`).

- Template-owned: `.config/` (strict tsconfig and oxlint bases, knip base, jscpd, Playwright, Lighthouse budgets, package versions, ignore lines), `scripts/`, `justfile`, `lefthook.yml`, `.oxfmtrc.json`, `stylelint.config.mjs`, `src/ui/` (the UI kit and its gallery), `tests/support/`, `tests/*.spec.ts`, `gallery.html`, `.mcp.json`, `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.github/`.
- Project-owned: `package.json`, `bun.lock`, `tsconfig.json`, `.oxlintrc.json` (bans, extra rules), `oxlint-debt.json`, `debt.json`, `.prettierignore`, `.gitignore` (`just setup` adds the lines of `.config/gitignore` it lacks), `.knip-suppressions.json`, `knip.config.ts`, `vite.config.ts`, `index.html`, `project.just`, `README.md`, `docs/brief.md`, `docs/taste.md`, `docs/shared-modules.md`, `.size-limit.json`, `tests/pages.ts`, `src/` except `src/ui/` (including `src/routes.ts` and `src/styles/tokens.css`), `public/`.

Project configs extend the template's bases, so a template update reaches them; `just config-check` fails if one turns a base option or rule off. `package.json` is project-owned, so a template update that adds or raises a package (tools in `.config/dev-deps.json`, React and ui-sdk in `.config/deps.json`) is applied by `just deps` (`just setup` runs it).

## UI kit
`src/ui/` holds the shared components, built on [ui-sdk](https://ui-sdk.dev) (`@ui-sdk/react`, Vercel, beta, Apache-2.0): ui-sdk gives behaviour, focus, keyboard and ARIA with no styles; each wrapper adds typed variants and styles its `data-ui` parts in its own CSS, reading only the design tokens in `src/styles/tokens.css` (OKLCH colors, type, space, sizes, radius, shadows, motion, layers). Components: AppShell, Page, Section, Stack, Row, Heading, Text, Code, Link (with `LinkProvider` for a client-side router), Button, Menu (actions and links, such as an account menu), Card, Badge, Callout, Progress, Spinner, Toasts (`notify()`), Dialog, Disclosure, Table, List, TextField (text, password, search, textarea), NumberField, SelectField, Autocomplete (text with suggestions), FileField, Checkbox, CheckboxGroup, RadioGroup, SegmentedControl, Slider, Fieldset, Switch, Tabs, Form, LoadView (with the `useLoad` hook: loading, failed, empty, there) and ErrorScreen, which `mount()` shows in place of a page that threw; its `onError` option gets every unhandled error. `gallery.html` shows each with every variant (`src/ui/gallery/`); design choices are made there. ui-sdk is pinned to an exact beta version in `.config/deps.json`: read its changelog before raising it.

New projects also start with two small modules of their own in `src/lib/`: `request()`, the only caller of `fetch`, and `useStored()`, the only user of `localStorage`; `.oxlintrc.json` bans the raw calls elsewhere in `src/`.

Tool versions are exact (`.config/dev-deps.json`), Dependabot leaves them alone, and bun installs no release younger than 3 days (`bunfig.toml`), so no project's gates change by themselves. `./bump-tools.sh` here moves them.

Skills (plugin `react-kit`): `project-kickoff` (brief, taste, tokens), `pick-palette`, `design-variants`, `add-component`, `new-screen`, `section-fit`, `visual-check`, `test-on-devices`, `profile-perf`, `new-module`, `promote-pattern`.

## Pages, routes and a stub API
`src/routes.ts` lists every address of the app once; `tests/pages.ts` turns each into a page for the browser checks (section fit, accessibility, HTML, links), and `just config-check` fails on a route without one. The checks and Lighthouse open the built app in `vite preview`, where no server runs, so an app with an API answers it there itself:

```ts
// vite.config.ts: the same demo answers in `vite dev` and `vite preview`
import type { Connect, Plugin } from "vite";

const orders = [{ id: 7, name: "Lamp" }];

function stubApi(): Plugin {
  const use = ({ middlewares }: { readonly middlewares: Connect.Server }): void => {
    middlewares.use("/api/orders", (_request, response) => {
      response.setHeader("Content-Type", "application/json");
      response.end(JSON.stringify(orders));
    });
  };
  return { name: "stub-api", configureServer: use, configurePreviewServer: use };
}
```

Keep the answers fixed (no clock, no random values), so a check fails only when the page changed. Leave the plugin out when `vite dev` proxies to a real server.

## Adopt in an existing app (debt mode)
Debt mode lets an existing app pass `just check` and the reusable CI on day one, without weakening any gate for new code: every debt list names exact files (or pages) that `origin/main` already has, and `just config-check` fails on a glob, a new file or an unknown entry.

1. Commit everything. In the app's folder run `uvx copier copy --overwrite --exclude 'src/**' --exclude '!src/ui/**' gh:Rasbandit/react-starter .` (add `-d repo_subdir=<path>` in a monorepo). It never deletes or changes a project-owned file the app has (`package.json`, `src/`, `index.html`, `vite.config.ts`, `README.md`, `.gitignore`, ...; `check.sh` proves it); `--overwrite` only answers copier's prompt for template-owned files the app already has (`AGENTS.md`, `lefthook.yml`, ...), so check `git diff` for those.
2. Wire the project files the template reads (`just config-check` lists what is still missing): `tsconfig.json` extends `./.config/tsconfig.base.json`; `.oxlintrc.json` extends the base and `./oxlint-debt.json`; `vite.config.ts` gets the template's `test.coverage` (`include: ["src/**"]`, and `exclude` lists the app's entry points by hand, such as `src/main.tsx`: exact files, no globs), `test.include` (any globs that leave out `tests/`, such as `src/**/*.test.{ts,tsx}` and `mock/**/*.test.ts`) `build.rolldownOptions.input` (add `gallery.html`) and `preview.headers` (the Content-Security-Policy production sends). An app with a client-side router (react-router) keeps `appType: "spa"`, lists its routes in `src/routes.ts` and takes them from there. Vitest runs under Node: a script with `bun --bun` breaks jsdom, so `just config-check` refuses it. The UI kit lands in `src/ui/` (an app with its own `src/ui/` moves it first).
3. Run `just setup` (adds `src/styles/tokens.css`, `tests/pages.ts` and the other project files from `.config/seeds/`, and the template's lines to `.gitignore`), then fix what `just typecheck` reports: compiler options have no debt list. Type fixes count as changed lines for `just coverage-changed` (90% of changed lines must run in a test), so fix them with as few executable-line changes as you can and add tests where the gate asks.
4. Remove suppression comments (`eslint-disable`, `@ts-expect-error`, ...; `just config-check` lists them), commit, and make sure `origin/main` has the app's files (debt is only for files it has). Then `just debt` writes each list:
   - `oxlint-debt.json`: each lint rule a file fails, off for that file only; `.knip-suppressions.json`: knip's findings.
   - `.prettierignore`: files that predate oxfmt (formatting them would mark every line changed and fail changed-line coverage); oxfmt and the format hooks skip them.
   - `debt.json` `"stylelint"`: each CSS rule a stylesheet fails, off for that file; `"ui"`: files ui-check fails today, per kind (`stylesheets` outside `src/ui`, `imports` of one, literal `colors`, `elements` built around the raw-element ban). A listed file that passes fails ui-check, so the list only shrinks.
5. Write the rest by hand, each with its reason:
   - `debt.json` `"pages"`: per page of `tests/pages.ts` whose HTML file `origin/main` has, the browser checks it fails for now: `"fit": true`, `"links": true`, `"axe": [rule ids]`, `"html": [html-validate rules]`, `"lighthouse": [assertions of .config/lighthouserc.json]` (home page only). Example: `{"pages": {"/": {"axe": ["color-contrast"], "lighthouse": ["categories:performance"]}}}`.
   - `debt.json` `"audit"`: advisories in the app's own dependencies it cannot fix yet: `{"audit": {"GHSA-...": {"reason": "no fixed release; we do not call the affected API", "issue": "#12"}}}`. One that no longer applies fails `just audit`.
6. `just check` passes, and the app calls `react-ci.yml` like any other. Pay the debt one entry at a time: remove it, run the gate, fix the code.

In a monorepo the app's `lefthook.yml` jobs `gitleaks` and `commit-msg` merge with root jobs of the same names (they run once; name the root's that way), its pre-push lint runs only when a push changes the app's files, and the app leaves `lefthook` out of its `package.json` (the root's runs the hooks; `just deps-check` enforces it and `"trustedDependencies": []`). `.oxfmtrc.json` pins indent and line endings, so a root `.editorconfig` (a Rust root's `indent_size = 4`) does not change the app's formatting.

Existing copies pass once `origin/main` has them; `just dup` fails on new ones.
