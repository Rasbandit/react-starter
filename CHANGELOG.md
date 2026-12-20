# Changelog

## Unreleased

- The accessibility check waits for a dialog to finish fading in before axe reads its colors (CI failed on the dialog close button mid-fade).
- Debt mode for every gate, so an adopted app passes `just check` and `react-ci.yml`: `just debt` also writes format debt (`.prettierignore`) and CSS and UI kit debt (`debt.json` `"stylelint"`, `"ui"`); browser and Lighthouse debt per page (`debt.json` `"pages"`) and a reasoned `bun audit` list (`debt.json` `"audit"`, `scripts/audit.sh`) are written by hand. `just config-check` takes only exact files `origin/main` already has, so new files get every rule; ui-check and audit fail on entries that no longer apply.
- `.gitignore` is project-owned; the template's lines live in `.config/gitignore` and `just setup` adds the missing ones (adopting no longer overwrites the app's `.gitignore`). `.lighthouseci/` is ignored. Upgrade: `uvx copier update`, then `just setup`.
- ui-check skips comments, flags everyday color words (`"red"`, `"tan"`) only as a color property's value, and bans `createElement`, the JSX runtime and capitalized aliases of banned tags outside `src/ui` (issue 3). It drops `.styl`, which typos flags.
- `just config-check`: `test.include` may list folders other than `tests/`; refuses `bun --bun` for Vitest and `appType: "mpa"` with a client-side router.
- `.oxfmtrc.json` pins indent, tabs and line endings (a monorepo root's `.editorconfig` changed them).
- Subfolder apps: no `lefthook` in `package.json` and `"trustedDependencies": []` (`just deps` and `just deps-check`); pre-push lint runs only when the push touches the app; `gitleaks` and `commit-msg` merge with root jobs of the same name.
- First template: Vite 8, React 19, TypeScript 7 strict, oxlint (type-aware, warnings as errors), oxfmt, Vitest with changed-line coverage, knip, jscpd, gitleaks, lefthook, debt mode, Claude Code rules, hooks and skills, reusable CI, monorepo subfolder support.
- `copier update` no longer recreates project-owned files a project deleted (`src/App.tsx`, `index.html`, ...).
- `just config-check` fails when `tsconfig.json` turns off a check `strict` implies (`strictNullChecks`, `noImplicitAny`, ...).
- `just config-check` fails on lint loosened another way: changed rule options (`complexity` 500), `ignorePatterns`, a nested `.oxlintrc.json` or `.eslintignore`, and suppression comments.
- `just config-check` fails when `vite.config.ts` leaves `src/**` out of the coverage report or a `vitest.config.*` replaces it; changed-line coverage passed untested files then.
- `.env.local` and `.env.*.local` (Vite's files for local secrets) are git-ignored.
- UI kit in `src/ui/` (template-owned) on ui-sdk (`@ui-sdk/react` 0.1.0-beta.26): Section, Stack, Row, Heading, Text, Link, Button, Card, Badge, Dialog, TextField, SelectField, Switch, Tabs; design tokens in `src/styles/tokens.css`; a gallery page (`gallery.html`).
- New gates: oxlint bans raw elements, `className` and `style` outside `src/ui`; `just lint-css` (stylelint: tokens only, OKLCH, reduced motion, focus); `just ui-check`; `just size` (size-limit); `just browser` (Playwright: section fit at 9 sizes, axe WCAG AAA, html-validate on the rendered DOM, links, console errors); `just lighthouse` (Lighthouse CI budgets); `just audit` in CI. `just config-check` also catches stylelint configs and `stylelint-disable`.
- `scripts/require-checks.sh` marks the CI checks as required on a new GitHub repo (refuses an existing one).
- Claude Code: UI edits wait for `docs/brief.md` and `docs/taste.md`; the Stop hook also runs stylelint and ui-check; SessionStart lists the UI components; Chrome DevTools MCP; the ui-sdk skill (`just skills`). Skills: `add-component`, `design-variants`, `pick-palette`, `new-screen`, `section-fit`, `visual-check`, `test-on-devices`, `profile-perf`.
- `just deps` also adds the runtime packages the template needs (`.config/deps.json`: React, ui-sdk).
- Project-owned files the template's code needs start from seeds in `.config/seeds/`; `just setup` adds any that are missing (`copier update` never writes a project-owned file) and `just config-check` fails until it does.
- Upgrading a project made before the UI kit: `uvx copier update`, then `just setup` (adds `src/styles/tokens.css`, `tests/pages.ts`, `.size-limit.json`, `docs/taste.md`, `public/favicon.svg`). Then take from the starter's template: `vite.config.ts` (`appType: "mpa"`, `test.include`, `build.rolldownOptions.input` with `gallery.html`; `just config-check` names what is missing), `tsconfig.json` (`include` adds `tests` and `.config/*.ts`) and `index.html` (meta description, favicon link). Run `just debt` for what the new UI bans find in existing code, then `just check`.
