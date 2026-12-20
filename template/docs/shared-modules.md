# Shared modules

Project-owned. One row per shared module; add rows with the `new-module` skill.

| Need | Use | Enforced by |
|---|---|---|
| Setting, environment variable | `src/config.ts` | `.oxlintrc.json` (`no-restricted-properties`: `.env`) |
| UI component (app shell, link, button, field, choice, dialog, toast, table, list, card, text, layout) | `src/ui/` (wraps `@ui-sdk/react`; every one shown in `src/ui/gallery/`) | `.config/oxlint.base.json` (raw elements, `className`, `style`), `just ui-check` (ui-sdk imports, stylesheets, gallery) |
| Design value (color, type, space, size, radius, shadow, motion, layer) | `src/styles/tokens.css` | `just lint-css` (literal values), `just ui-check` (colors in code) |
