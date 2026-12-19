# Changelog

## Unreleased

- First template: Vite 8, React 19, TypeScript 7 strict, oxlint (type-aware, warnings as errors), oxfmt, Vitest with changed-line coverage, knip, jscpd, gitleaks, lefthook, debt mode, Claude Code rules, hooks and skills, reusable CI, monorepo subfolder support.
- `copier update` no longer recreates project-owned files a project deleted (`src/App.tsx`, `index.html`, ...).
- `just config-check` fails when `tsconfig.json` turns off a check `strict` implies (`strictNullChecks`, `noImplicitAny`, ...).
- `just config-check` fails on lint loosened another way: changed rule options (`complexity` 500), `ignorePatterns`, a nested `.oxlintrc.json` or `.eslintignore`, and suppression comments.
- `just config-check` fails when `vite.config.ts` leaves `src/**` out of the coverage report or a `vitest.config.*` replaces it; changed-line coverage passed untested files then.
- `.env.local` and `.env.*.local` (Vite's files for local secrets) are git-ignored.
