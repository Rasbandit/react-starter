# Starter rules (this repo)

- `template/` is the copier template; `plugin/` holds the Claude Code skills; `.github/workflows/react-ci.yml` is the CI every project calls.
- `./check.sh` renders the template into a temp dir, runs every gate there, and proves each gate rejects a bad example. Run it before calling a change done.
- A new gate needs a bad example in `check.sh` with the reason it must fail.
- A lesson learned in a project lands here as, in order of preference: a lint or ban, a compiler option, a gate, a hook, a skill, one line in `template/AGENTS.md`.
- The UI kit is `template/src/ui/` (components on ui-sdk, their CSS, the gallery), template-owned; design values live in the project-owned `template/src/styles/tokens.css`. Its rules: the "UI kit" section of `template/AGENTS.md`. A new component appears in the gallery and its gates in `check.sh`.
- Add a line under "Unreleased" in `CHANGELOG.md` for each change.
