#!/usr/bin/env bash
# Every app has a light and a dark theme and follows the system's setting. Fails when:
# - src/styles/tokens.css does not set `color-scheme: light dark` on :root (a fixed one belongs under a selector of a
#   theme switch, such as :root[data-theme="dark"]);
# - a token holds a color without its pair: --color-x: light-dark(light, dark), and the color of a --shadow-x too;
# - a page's HTML lacks <meta name="color-scheme" content="light dark">, or its theme-color pair is not
#   --color-background's two values (gallery.html, the template's, needs no theme-color).
# An app from before this rule stays light until its tokens have dark values: debt.json, {"theme": "why it is light only"}.
# Then its tokens must be light throughout, so it is never half dark.
set -euo pipefail
cd "$(dirname "$0")/.."
script=$(cat <<'JS'
  const errors = [];
  const css = (await Bun.file("src/styles/tokens.css").text()).replace(/\/\*[\s\S]*?\*\//g, "");
  const debt = await Bun.file("debt.json").json();
  // Rules whose selector is :root alone; a theme switch's are more specific and may fix the scheme.
  const root = [...css.matchAll(/(?:^|[};])\s*:root\s*\{([^{}]*)\}/g)].map(([, body]) => body).join(";");
  const scheme = /(?:^|[;\s])color-scheme:\s*([^;]+)/.exec(root)?.[1].trim().replace(/\s+/g, " ");
  const COLOR = "(?:(?:oklch|oklab|lch|lab|rgba?|hsla?|hwb|color|var|color-mix)\\([^()]*(?:\\([^()]*\\)[^()]*)*\\)|transparent)";
  const pair = new RegExp(`light-dark\\(\\s*(${COLOR})\\s*,\\s*(${COLOR})\\s*\\)`, "g");
  const tokens = [...css.matchAll(/(--[\w-]+)\s*:\s*([^;}]+)/g)].map(([, name, value]) => ({ name, value: value.trim().replace(/\s+/g, " ") }));
  const single = tokens.filter(({ value }) => /\b(?:oklch|oklab|lch|lab|rgba?|hsla?|hwb|color|color-mix|light-dark)\(|#[0-9a-f]{3,8}\b/i.test(value.replace(pair, "")));
  const pages = [...new Bun.Glob("*.html").scanSync(".")].sort();

  if (debt.theme !== undefined) {
    if (typeof debt.theme !== "string" || !debt.theme.trim()) errors.push('debt.json: "theme" is the reason this app is light only');
    if (scheme !== "light" || css.includes("light-dark(")) {
      errors.push("tokens.css is half dark: debt.json's \"theme\" says light only, so set color-scheme: light and one value per color, or finish the pairs and remove that entry");
    }
  } else if (scheme !== "light dark" && !css.includes("light-dark(")) {
    errors.push(`src/styles/tokens.css has one theme (color-scheme: ${scheme ?? "not set"}): give its ${single.length} colors a dark value, --color-x: light-dark(light, dark), and set color-scheme: light dark on :root (skill: pick-palette; the starter's own pairs: .config/seeds/src/styles/tokens.css.seed). To stay light only for now: {"theme": "why"} in debt.json`);
  } else {
    if (scheme !== "light dark") errors.push(`src/styles/tokens.css: :root must set color-scheme: light dark, not ${scheme ?? "nothing"}, so the app follows the system`);
    for (const { name, value } of single) errors.push(`src/styles/tokens.css: ${name} needs a value for both themes: light-dark(light, dark), not ${value}`);
    const ground = [...(tokens.find((t) => t.name === "--color-background")?.value ?? "").matchAll(pair)][0]?.slice(1) ?? [];
    for (const f of pages) {
      const metas = [];
      await new HTMLRewriter()
        .on("meta", { element: (e) => void metas.push(Object.fromEntries(e.attributes)) })
        .transform(new Response(await Bun.file(f).text()))
        .text();
      if (metas.find((m) => m.name === "color-scheme")?.content !== "light dark") {
        errors.push(`${f}: add <meta name="color-scheme" content="light dark" />, or a dark system shows a white page until the styles load`);
      }
      if (f === "gallery.html") continue;
      for (const [i, theme] of ["light", "dark"].entries()) {
        const bar = metas.find((m) => m.name === "theme-color" && m.media === `(prefers-color-scheme: ${theme})`);
        if (bar?.content !== ground[i]) errors.push(`${f}: add <meta name="theme-color" media="(prefers-color-scheme: ${theme})" content="${ground[i]}" /> (--color-background's ${theme} value)`);
      }
    }
  }
  for (const e of errors) console.error(`theme-check: ${e}`);
  process.exit(errors.length ? 1 : 0);
JS
)
bun -e "$script"
