---
name: promote-pattern
description: Turn a repeated correction or a proven module into a rule every project gets. Use when the owner corrects the same thing twice or a module proves useful beyond one project.
---

Work in the starter repo (`_src_path` in `.copier-answers.yml`), on a branch.

Pick the first form that fits:

1. Lint or ban: `template/.config/oxlint.base.json` (every project, on update), `template/stylelint.config.mjs` (CSS), `template/scripts/ui-check.sh` (UI kit rules), or a ban in `template/.oxlintrc.json` (new projects only; tell existing projects to add it).
2. Compiler option: `template/.config/tsconfig.base.json` (`just config-check` keeps projects from turning it off).
3. Gate: a recipe in `template/justfile` (and `check`), run by `.github/workflows/react-ci.yml`.
4. Hook: `template/.claude/settings.json.jinja` or `template/lefthook.yml.jinja`.
5. UI component or variant: `template/src/ui/` plus its gallery entry (owner's yes first; skill: `add-component`). A new token goes in `template/src/styles/tokens.css` (new projects only; tell existing projects to add it).
6. Skill: `plugin/skills/`.
7. One line in `template/AGENTS.md`.

Deduplicate knowledge, not look-alike text: promote only what encodes the same decision.

Add a bad example and a clean one to `check.sh` so it proves the rule. Add a line under "Unreleased" in `CHANGELOG.md`. Run `./check.sh`. After the merge, update each project: `uvx copier update`, then `just setup && just debt && just check` (debt lists what the new rule finds).
