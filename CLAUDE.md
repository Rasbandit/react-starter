# Starter rules (this repo)

- `template/` is the copier template; `plugin/` holds the Claude Code skills; `.github/workflows/react-ci.yml` is the CI every project calls.
- `./check.sh` renders the template into a temp dir, runs every gate there, and proves each gate rejects a bad example. Run it before calling a change done.
- A new gate needs a bad example in `check.sh` with the reason it must fail.
- A lesson learned in a project lands here as, in order of preference: a lint or ban, a compiler option, a gate, a hook, a skill, one line in `template/AGENTS.md`.
- The UI kit (components, design tokens, gallery, UI skills) is not part of this starter yet; it is being defined separately. Its slot: `src/ui/`, the "UI kit" section of `template/AGENTS.md`, and the UI row of `template/docs/shared-modules.md`.
- Add a line under "Unreleased" in `CHANGELOG.md` for each change.
