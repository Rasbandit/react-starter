---
name: add-component
description: Add a shared UI component to src/ui, wrapping ui-sdk. Use only when no component or variant can do the job. Requires the owner's approval first.
---

1. Stop and ask the owner: what it is for, why a variant of an existing component is not enough. Continue only on a yes.
2. Work in the starter repo (`_src_path` in `.copier-answers.yml`), in `template/src/ui/`, on a branch: `src/ui/` is template-owned, so every project gets it on `copier update`.
3. If ui-sdk ships it (`node_modules/@ui-sdk/react/docs/llms.txt` lists every component), wrap that: read its page in `docs/components/`, follow the ui-sdk skill. Build from `@ui-sdk/core` behaviours only when it ships nothing close.
4. Write `Name.tsx`: typed variant and size props (unions, no booleans that switch behaviour), no `className` or `style` prop, a `data-ui` name on each part. Write `name.css`: style those `data-ui` parts, reading tokens only; motion inside `prefers-reduced-motion: no-preference`. A missing token goes in `template/src/styles/tokens.css` and is a note for existing projects.
5. Show it with every variant in a sample group in `src/ui/gallery/` (`just ui-check` fails otherwise), and add a test for what a user sees (role and label queries).
6. Add a row to `docs/shared-modules.md` if it covers a new need. Run `./check.sh`, add a `CHANGELOG.md` line.
