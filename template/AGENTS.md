# Rules for AI agents and contributors

Template-owned: `copier update` overwrites this file. Project rules go in `docs/brief.md`.

## Reuse first
- Before writing a component, hook, helper, type or constant, read [`docs/shared-modules.md`](docs/shared-modules.md) and search `src/` by behaviour. Extend what exists.
- A second copy of any logic means: move it to one module, repoint every caller, add a row to the table, and ban the raw call in `.oxlintrc.json` (skill: `new-module`). `just dup` fails on copied blocks.
- Deduplicate knowledge, not look-alike text: code that looks the same but encodes different decisions stays separate.
- One import path per item: after a move, repoint callers; leave no re-export alias or barrel file behind.
- Settings and environment variables are read only in `src/config.ts`.

## UI kit
Not chosen yet. Components, design tokens and UI rules will come from the starter's UI kit; until then keep UI
plain and semantic (`main`, `section`, `button`, not `div` soup), and put shared components in `src/ui/`.

## Code
- Write the failing test first. A test checks behaviour a user or caller sees, not a restated constant or the implementation's own logic. Query by role and label (Testing Library), not by test id or class.
- Named exports only (config files excepted). No bool props or parameters that switch behaviour: use a union type or two components.
- No `any`, no `!` non-null assertions, no `as` casts to silence types: narrow instead.
- No suppression comments (`oxlint-disable`, `@ts-ignore`, `@ts-expect-error`; `just config-check` fails on them). If a rule is wrong here, ask.

## Gates
- Warnings are errors. Do not loosen a lint, a compiler option or a gate, and do not edit template-owned files (`.config/`, `scripts/`, `justfile`, `lefthook.yml`, `.oxfmtrc.json`, this file); ask. `just config-check` fails when a project config turns off what the template's base turns on.
- `just check` must pass before work is done. The Stop hook type-checks and lints the files you changed; it lets you stop on a second try, so a red lint there is still your work to fix.
- Changed lines need tests: `just coverage-changed` fails when under 90% of the changed executable lines ran in a test.
- When a correction repeats, use the `promote-pattern` skill.
