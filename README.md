# react-starter

A copier template for strict React apps (Vite, React 19, TypeScript 7) where AI agents reuse shared modules instead of copying code. It renders into a repo of its own or into a subfolder of a monorepo (for example `web/` beside a Rust server).

New app: `uvx copier copy gh:Rasbandit/react-starter <dir>`, then `git init && just setup`, then run the `project-kickoff` skill in Claude Code.
In a monorepo: `uvx copier copy -d repo_subdir=web gh:Rasbandit/react-starter web`; the app's `README.md` lists the three root files to wire in (lefthook `extends`, a CI job, a Dependabot entry).
Update an app: `uvx copier update` inside it, then `just setup && just check`.
Needs: bun, Node 22.12+, just, uv, gitleaks, jq.

## Gates
`just check` runs all of these except secrets; `./check.sh` here proves each one rejects a bad example.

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
| Secrets | gitleaks, on commit and in CI | lefthook / `just secrets` |
| Commit subject: conventional, at most 50 chars | `scripts/commit-msg.sh`, on commit and in CI | `just commits BASE HEAD` |

Why these tools: the official Vite React template (create-vite 9) ships oxlint and TypeScript 7. typescript-eslint does not support TypeScript 7 (its peer range stops below 6.1), so type-aware rules come from oxlint's tsgolint backend, which is built on TypeScript 7. oxfmt is the oxc formatter that pairs with it.

CI: each app calls `.github/workflows/react-ci.yml` here, pinned to the starter commit it was rendered from (jobs: check, commits, secrets); a monorepo job passes `working-directory`. Third-party actions are pinned to commit SHAs.
Claude Code: SessionStart prints `docs/shared-modules.md`; PostToolUse formats the file just written; Stop type-checks and lints the files changed since the merge base with `origin/main`. Hook bypasses (`--no-verify`, `LEFTHOOK=0`) are denied; template-owned files ask before an edit.

## Who owns what
`copier update` merges template changes into template-owned files and never touches project-owned ones, not even to recreate one the project deleted (`_skip_if_exists` and `_exclude` in `copier.yml`).

- Template-owned: `.config/` (strict tsconfig and oxlint bases, knip base, jscpd, tool versions), `scripts/`, `justfile`, `lefthook.yml`, `.oxfmtrc.json`, `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.github/`, `.gitignore`.
- Project-owned: `package.json`, `bun.lock`, `tsconfig.json`, `.oxlintrc.json` (bans, extra rules), `oxlint-debt.json`, `.knip-suppressions.json`, `knip.config.ts`, `vite.config.ts`, `index.html`, `project.just`, `README.md`, `docs/brief.md`, `docs/shared-modules.md`, `src/`, `public/`.

Project configs extend the template's bases, so a template update reaches them; `just config-check` fails if one turns a base option or rule off. `package.json` is project-owned, so a template update that adds or raises a tool is applied by `just deps` (`just setup` runs it).

## UI kit: an empty slot
No component library, design tokens, gallery or UI skills yet; they are being defined separately. The slot: `src/ui/`, the "UI kit" section of `template/AGENTS.md`, and the UI row of `template/docs/shared-modules.md`.

## Adopt in an existing app (debt mode)
1. Commit everything. In the app's folder run `uvx copier copy --exclude src gh:Rasbandit/react-starter .` (add `-d repo_subdir=<path>` in a monorepo); project-owned files that exist are kept. copier asks before overwriting a template-owned file the app already has (often `.gitignore`); say yes, then add your lines back from `git diff`. Make `tsconfig.json` extend `./.config/tsconfig.base.json` and `.oxlintrc.json` extend the base and `./oxlint-debt.json`, and give `vite.config.ts` the template's `test.coverage` (`include: ["src/**"]`); `just config-check` lists what is still missing.
2. Run `just setup`, then fix what `just typecheck` reports (compiler options have no debt list).
3. Remove suppression comments (`eslint-disable`, `@ts-expect-error`, ...; `just config-check` lists them), then run `just debt`. Each lint rule a file fails today is turned off for that file only in `oxlint-debt.json`, and knip's findings go to `.knip-suppressions.json`. Then `just lint` and `just unused` pass, and new files get every rule.
4. Pay the debt one entry at a time: remove a file from an entry, run `just lint`, fix it.

Existing copies pass once `origin/main` has them; `just dup` fails on new ones.
