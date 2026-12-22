# Rules for AI agents and contributors

Template-owned: `copier update` overwrites this file. Project rules go in `docs/brief.md`.

## Reuse first
- Before writing a component, hook, helper, type or constant, read [`docs/shared-modules.md`](docs/shared-modules.md) and search `src/` by behaviour. Extend what exists.
- A second copy of any logic means: move it to one module, repoint every caller, add a row to the table, and ban the raw call in `.oxlintrc.json` (skill: `new-module`). `just dup` fails on copied blocks.
- Deduplicate knowledge, not look-alike text: code that looks the same but encodes different decisions stays separate.
- One import path per item: after a move, repoint callers; leave no re-export alias or barrel file behind.
- Settings and environment variables are read only in `src/config.ts`.

## UI kit
Components wrap [ui-sdk](https://ui-sdk.dev) (`@ui-sdk/react`, beta: behaviour, focus and ARIA, no styles) and are styled only through design tokens. Never build one-off UI.
- Before writing UI: read `docs/brief.md`, `docs/taste.md`, the gallery (`just build`, then `/gallery.html` in `vite preview`) and `src/ui/`. For ui-sdk itself follow its skill (`.claude/skills/ui-sdk`, `just skills`) and read `node_modules/@ui-sdk/react/docs/llms.txt`.
- Reuse a component; if it does not fit, add a variant in `src/ui/` and show it in the gallery. A new component needs the owner's yes (skill: `add-component`). Anything ui-sdk ships (select, menu, tabs, tooltip, combobox...) is wrapped from it, never hand-built. A text field with suggestions that keeps free text is `Autocomplete` (not `datalist`); a closed choice is `SelectField`.
- Who owns what: `src/styles/tokens.css` is the only place for design values (OKLCH colors, type, space, sizes, radius, shadows, motion, layers); the project owns it and `docs/taste.md`. `src/ui/` (components, their CSS, the gallery) is template-owned: change it in the starter (skill: `promote-pattern`), and `copier update` brings it.
- App code composes `src/ui` components only: no raw `div`, `span`, `p`, headings, `a`, `button` or form elements, no `className` or `style` (`just lint`), no ui-sdk import, stylesheet or literal color (`just ui-check`). Layout is `Section`, `Stack` and `Row` with token gaps.
- An app with several pages renders `AppShell` (banner, nav and main landmarks) in a page whose root is `<div id="root">`, not `<main>`. With a client-side router, wrap the app once in `LinkProvider` with a `render` function declared at module level (react-router: `({ href, ...rest }) => <RouterLink to={href} {...rest} />`); every `Link` whose href starts with `/` then navigates through it. Mark the nav link of the page shown with `current="page"`.
- Status speaks one `Tone` (`neutral`, `info`, `success`, `warning`, `danger`) in `Badge`, `Callout` and `notify()`; place `<Toasts />` once. Lists are `List` and `ListItem`, data rows a `Table`, inline code `Code`. Actions and links behind one button (an account menu) are a `Menu`.
- Errors: `mount()` (`src/ui/mount.tsx`) shows `ErrorScreen` in place of a page that threw, never a blank one. Its `onError` gets every unhandled error (rendering, event handlers, promises): the one place to connect an error service, in `src/main.tsx`.
- Data: `request()` (`src/lib/http.ts`) asks the server and checks the answer's shape; `useLoad(key, load)` runs it; `<LoadView>` shows loading, failed (with "Try again"), empty and there. Never leave one of the four out. One request for many items, never one per item in a loop.
- A page starts with `Page` (title, lead, back link, actions); fields go in a `Form`, which takes one submit at a time and shows why it failed: let `onSubmit` reject (`request()` does).
- Two themes, always: the app follows the system's light or dark setting, live, with no script and no switch. Every color in `src/styles/tokens.css` is a pair, `light-dark(light, dark)`; choose both values together. Never fix `color-scheme`, never ask for `prefers-color-scheme` in CSS or code. An inline SVG draws in `currentcolor`; an image that vanishes on one ground gets two files in a `<picture>` with `media="(prefers-color-scheme: dark)"`.
- Component CSS styles its own `data-ui` parts and reads tokens; a literal value, a bare element or class selector, or motion outside `prefers-reduced-motion` fails `just lint-css`.
- Sections size themselves: a card takes the height its text needs; artwork shrinks into what is left, never a fixed share of the height. A `Section` with `height="screen"` is checked at every screen size (skill: `section-fit`). 
- Pages: every address is listed once, in `src/routes.ts`. The router reads it (react-router: `const SCREENS: Record<Route, ReactElement>`, then `ROUTES.map((path) => <Route key={path} path={path} element={SCREENS[path]} />)`), and the browser checks open each one. A route with a parameter needs an example address in `tests/pages.ts` (`DETAILS`). A page that is an HTML file of its own goes in `tests/pages.ts` and in `build.rolldownOptions.input`. `just config-check` fails on a page nothing checks.
- A page that needs a server is checked against a stub: a Vite plugin in `vite.config.ts` whose `configureServer` and `configurePreviewServer` answer `/api/*` with fixed demo data, so `bun run dev`, the browser checks and Lighthouse see the page filled, not its error state.
- Loading: content in its final place on first paint (sized media, space reserved for late content), no layout shift, scripts and heavy parts last. `just lighthouse` and `just size` hold the budgets; whether it looks right is checked by eye (skill: `visual-check`).

## Code
- Write the failing test first. A test checks behaviour a user or caller sees, not a restated constant or the implementation's own logic. Query by role and label (Testing Library), not by test id or class.
- Named exports only (config files excepted). No bool props or parameters that switch behaviour: use a union type or two components.
- No `any`, no `!` non-null assertions, no `as` casts to silence types: narrow instead.
- No suppression comments (`oxlint-disable`, `@ts-ignore`, `@ts-expect-error`; `just config-check` fails on them). If a rule is wrong here, ask.

## Gates
- Warnings are errors. Do not loosen a lint, a compiler option, a budget or a gate, and do not edit template-owned files (`.config/`, `scripts/`, `justfile`, `lefthook.yml`, `.oxfmtrc.json`, `stylelint.config.mjs`, `src/ui/`, `tests/support/`, `tests/*.spec.ts`, this file); ask. `just config-check` fails when a project config turns off what the template's base turns on.
- Work is done when CI is green at the last commit you pushed (`gh pr checks`), not when a local run passed. Locally run the gate you are working on (`just lint`, `just test`), or `just check` for all of them (it builds the app and runs the browser checks and Lighthouse in the system Chrome). After a visible change, also run the `visual-check` skill. The Stop hook (yours and each subagent's) type-checks and lints the files you changed; it lets you stop on a second try, so a red lint there is still your work to fix.
- Changed lines need tests: `just coverage-changed` fails when under 90% of the changed executable lines ran in a test.
- When a correction repeats, use the `promote-pattern` skill.
