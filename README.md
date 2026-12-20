# react-starter

A copier template for strict React apps (Vite, React 19, TypeScript 7) where AI agents reuse shared modules and a shared UI kit instead of copying code. It renders into a repo of its own or into a subfolder of a monorepo (for example `web/` beside a Rust server).

New app: `uvx copier copy gh:Rasbandit/react-starter <dir>`, then `git init && just setup`, then run the `project-kickoff` skill in Claude Code.
In a monorepo: `uvx copier copy -d repo_subdir=web gh:Rasbandit/react-starter web`; the app's `README.md` lists the three root files to wire in (lefthook `extends`, a CI job, a Dependabot entry).
Update an app: `uvx copier update` inside it, then `just setup && just check` (`just setup` also adds project files a newer template needs, from `.config/seeds/`; see the CHANGELOG for upgrade steps).
Needs: bun, Node 22.12+, just, uv, gitleaks, jq, Google Chrome (browser checks and Lighthouse).
Required checks on a new GitHub repo: after the first CI run, `scripts/require-checks.sh OWNER/REPO` (it refuses a repo older than a week or one that already has a ruleset or branch protection; `--dry-run` prints the ruleset).

## Gates
`just check` runs all of these except secrets and audit; `./check.sh` here proves each one rejects a bad example.

| Gate | Tool | Recipe |
|---|---|---|
| Format | oxfmt (`.oxfmtrc.json`), on commit | `just fmt-check` |
| Strict TypeScript (`strict`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`, ...) | tsc 7 (`.config/tsconfig.base.json`) | `just typecheck` |
| Strict lints with type information, warnings as errors, shared-module bans | oxlint + tsgolint (`.config/oxlint.base.json`, `.oxlintrc.json`) | `just lint` |
| Tests | Vitest, Testing Library, jsdom | `just test` |
| Changed-line coverage: 90% of lines changed since `origin/main` ran in a test | `scripts/coverage-changed.sh` on Vitest's lcov | `just coverage-changed` |
| Unused files, exports, types, dependencies | knip | `just unused` |
| Copy-paste: a copy that `origin/main` lacks fails | jscpd | `just dup` |
| Project configs do not turn off or loosen what the template's bases turn on; no other lint config or ignore file; no suppression comments | `scripts/config-check.sh` | `just config-check` |
| The template's tools are in `package.json` at the template's versions | `scripts/deps.sh` (`.config/dev-deps.json`) | `just deps-check` / `just deps` |
| No one-off UI: raw `div`, `span`, `p`, headings, `a`, `button`, form elements, `className` and `style` are errors outside `src/ui` | oxlint (`react/forbid-*` in `.config/oxlint.base.json`) | `just lint` |
| CSS reads tokens only (no literal colors, sizes, spacing, fonts, radius, shadows, layers), OKLCH, reduced motion, focus styles, no bare element or class selectors | stylelint (`stylelint.config.mjs`) | `just lint-css` |
| UI kit rules: ui-sdk and stylesheets only in `src/ui`, every component in the gallery, no literal colors in code | `scripts/ui-check.sh` | `just ui-check` |
| Bundle size budget (JS and CSS, brotli) | size-limit (`.size-limit.json`) | `just size` |
| Section fit at 9 screen sizes, axe at WCAG 2.2 AAA (dialogs open too), rendered HTML (html-validate), same-site links and fragments, console errors | Playwright in Chrome (`tests/`, pages in `tests/pages.ts`) | `just browser` |
| Performance budgets: Lighthouse scores, largest paint, layout shift, blocking time, page and script weight | Lighthouse CI (`.config/lighthouserc.json`) | `just lighthouse` |
| Known vulnerabilities (high and critical) | `bun audit`, in CI | `just audit` |
| Secrets | gitleaks, on commit and in CI | lefthook / `just secrets` |
| Commit subject: conventional, at most 50 chars | `scripts/commit-msg.sh`, on commit and in CI | `just commits BASE HEAD` |

Why these tools: the official Vite React template (create-vite 9) ships oxlint and TypeScript 7. typescript-eslint does not support TypeScript 7 (its peer range stops below 6.1), so type-aware rules come from oxlint's tsgolint backend, which is built on TypeScript 7. oxfmt is the oxc formatter that pairs with it.

CI: each app calls `.github/workflows/react-ci.yml` here, pinned to the starter commit it was rendered from (jobs: check, commits, secrets); a monorepo job passes `working-directory`. Third-party actions are pinned to commit SHAs.
Claude Code: SessionStart prints `docs/shared-modules.md` and the UI components; PreToolUse blocks UI edits until `docs/brief.md` and `docs/taste.md` are written; PostToolUse formats the file just written; Stop type-checks, lints (oxlint, stylelint) and runs ui-check on the files changed since the merge base with `origin/main`. `.mcp.json` adds the Chrome DevTools MCP for the visual and performance skills; `just setup` installs the ui-sdk skill from the installed package. Hook bypasses (`--no-verify`, `LEFTHOOK=0`) are denied; template-owned files ask before an edit.

## Who owns what
`copier update` merges template changes into template-owned files and never touches project-owned ones, not even to recreate one the project deleted (`_skip_if_exists` and `_exclude` in `copier.yml`).

- Template-owned: `.config/` (strict tsconfig and oxlint bases, knip base, jscpd, Playwright, Lighthouse budgets, package versions), `scripts/`, `justfile`, `lefthook.yml`, `.oxfmtrc.json`, `stylelint.config.mjs`, `src/ui/` (the UI kit and its gallery), `tests/support/`, `tests/*.spec.ts`, `gallery.html`, `.mcp.json`, `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.github/`, `.gitignore`.
- Project-owned: `package.json`, `bun.lock`, `tsconfig.json`, `.oxlintrc.json` (bans, extra rules), `oxlint-debt.json`, `.knip-suppressions.json`, `knip.config.ts`, `vite.config.ts`, `index.html`, `project.just`, `README.md`, `docs/brief.md`, `docs/taste.md`, `docs/shared-modules.md`, `.size-limit.json`, `tests/pages.ts`, `src/` except `src/ui/` (including `src/styles/tokens.css`), `public/`.

Project configs extend the template's bases, so a template update reaches them; `just config-check` fails if one turns a base option or rule off. `package.json` is project-owned, so a template update that adds or raises a package (tools in `.config/dev-deps.json`, React and ui-sdk in `.config/deps.json`) is applied by `just deps` (`just setup` runs it).

## UI kit
`src/ui/` holds the shared components, built on [ui-sdk](https://ui-sdk.dev) (`@ui-sdk/react`, Vercel, beta, Apache-2.0): ui-sdk gives behaviour, focus, keyboard and ARIA with no styles; each wrapper adds typed variants and styles its `data-ui` parts in its own CSS, reading only the design tokens in `src/styles/tokens.css` (OKLCH colors, type, space, sizes, radius, shadows, motion, layers). Components: Section, Stack, Row, Heading, Text, Link, Button, Card, Badge, Dialog, TextField (input and textarea), SelectField, Switch, Tabs. `gallery.html` shows each with every variant (`src/ui/gallery/`); design choices are made there. ui-sdk is pinned to an exact beta version in `.config/deps.json`: read its changelog before raising it.

Skills (plugin `react-kit`): `project-kickoff` (brief, taste, tokens), `pick-palette`, `design-variants`, `add-component`, `new-screen`, `section-fit`, `visual-check`, `test-on-devices`, `profile-perf`, `new-module`, `promote-pattern`.

## Adopt in an existing app (debt mode)
1. Commit everything. In the app's folder run `uvx copier copy --exclude 'src/**' --exclude '!src/ui/**' gh:Rasbandit/react-starter .` (add `-d repo_subdir=<path>` in a monorepo); project-owned files that exist are kept. copier asks before overwriting a template-owned file the app already has (often `.gitignore`); say yes, then add your lines back from `git diff`. Make `tsconfig.json` extend `./.config/tsconfig.base.json` and `.oxlintrc.json` extend the base and `./oxlint-debt.json`, and give `vite.config.ts` the template's `test.coverage` (`include: ["src/**"]`), `test.include` (`src/**/*.test.{ts,tsx}`) and `build.rolldownOptions.input` (add `gallery.html`); `just config-check` lists what is still missing. The UI kit lands in `src/ui/` (an app with its own `src/ui/` should move it first); `just setup` adds `src/styles/tokens.css` and the other project files it needs from `.config/seeds/`.
2. Run `just setup`, then fix what `just typecheck` reports (compiler options have no debt list).
3. Remove suppression comments (`eslint-disable`, `@ts-expect-error`, ...; `just config-check` lists them), then run `just debt`. Each lint rule a file fails today is turned off for that file only in `oxlint-debt.json`, and knip's findings go to `.knip-suppressions.json`. Then `just lint` and `just unused` pass, and new files get every rule.
4. Pay the debt one entry at a time: remove a file from an entry, run `just lint`, fix it.

Existing copies pass once `origin/main` has them; `just dup` fails on new ones.
