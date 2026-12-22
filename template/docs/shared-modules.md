# Shared modules

Project-owned. One row per shared module; add rows with the `new-module` skill.

| Need | Use | Enforced by |
|---|---|---|
| Setting, environment variable | `src/config.ts` | `.oxlintrc.json` (`no-restricted-properties`: `.env`) |
| Address of a page | `src/routes.ts` | `just config-check` (router code spells no path; every route has browser checks) |
| Request to a server | `src/lib/http.ts` (`request()`, `HttpError`) | `.oxlintrc.json` (`no-restricted-globals`: `fetch`) |
| Data a page shows: loading, failed, empty, there | `src/ui/useLoad.ts`, shown by `src/ui/LoadView.tsx` | review |
| Value this browser remembers | `src/lib/storage.ts` (`useStored()`) | `.oxlintrc.json` (`no-restricted-globals`: `localStorage`) |
| UI component (app shell, page, link, button, form, field, choice, dialog, toast, table, list, card, text, layout) | `src/ui/` (wraps `@ui-sdk/react`; every one shown in `src/ui/gallery/`) | `.config/oxlint.base.json` (raw elements, `className`, `style`), `just ui-check` (ui-sdk imports, stylesheets, gallery) |
| Design value (color, type, space, size, radius, shadow, motion, layer) | `src/styles/tokens.css` | `just lint-css` (literal values), `just ui-check` (colors in code) |
