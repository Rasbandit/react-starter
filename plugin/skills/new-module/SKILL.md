---
name: new-module
description: Create a shared module (component, hook, helper, type, wrapper around a library or browser API) or extract repeated logic into one. Use before writing anything that more than one place could call.
---

1. Search first: read `docs/shared-modules.md`, then grep `src/` by behaviour (what it does), not only by name. If something close exists, extend it and stop here.
2. Write the failing test, then the module: one file under `src/` (components and hooks in `src/ui/` or next to their feature, helpers in `src/lib/`), named exports only.
3. Repoint every existing copy to the module in the same change. `just dup` and `just unused` must pass; leave no re-export alias behind.
4. Add a row to `docs/shared-modules.md`: need, module, what enforces it.
5. Ban the raw call it replaces in `.oxlintrc.json`: `no-restricted-imports` for a library, `no-restricted-globals` for a browser global (`fetch`, `localStorage`), `no-restricted-properties` for a property. Give a `message` that names the module, and an override that turns the ban off for the module's own file only.
6. Prove the ban: use the raw API once outside the module, run `just lint`, see it fail, delete the use. Run `just check`.
