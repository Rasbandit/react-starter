#!/usr/bin/env bash
# Every app has a light and a dark theme and follows the system's setting. Fails when:
# - src/styles/tokens.css does not set `color-scheme: light dark` on :root (a fixed one belongs under a selector of a
#   theme switch, such as :root[data-theme="dark"]), or sets one for part of the page;
# - in either theme, a text token has under 7:1 contrast on a ground the kit puts it on (hovered and disabled controls
#   too, which axe does not see), or a control's outline or the focus ring under 3:1;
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
  // Every rule that sets color-scheme. A theme switch's selector asks for a state of the root and may fix the scheme.
  const schemes = [...css.matchAll(/([^{};]*)\{([^{}]*)\}/g)].flatMap(([, selector, body]) =>
    [...body.matchAll(/(?:^|[;\s])color-scheme:\s*([^;]+)/g)].map(([, value]) => ({ selector: selector.trim(), value: value.trim().replace(/\s+/g, " ") })),
  );
  const isSwitch = ({ selector }) => /^:root(\[|\.|:has\()/.test(selector);
  const always = schemes.filter((s) => !isSwitch(s));
  const scheme = (always.find((s) => s.value !== "light dark") ?? always[0])?.value;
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
  // Relative luminance of an oklch() literal, as WCAG counts it; undefined for var(), a mix or a see-through color.
  const luminance = (value) => {
    const [, l, c, h] = /^oklch\(\s*([\d.]+)%\s+([\d.]+)\s+([\d.]+)(?:deg)?\s*\)$/.exec(value ?? "") ?? [];
    if (l === undefined) return undefined;
    const [L, a, b] = [l / 100, c * Math.cos((h * Math.PI) / 180), c * Math.sin((h * Math.PI) / 180)];
    const [x, y, z] = [L + 0.3963377774 * a + 0.2158037573 * b, L - 0.1055613458 * a - 0.0638541728 * b, L - 0.0894841775 * a - 1.291485548 * b].map((n) => n ** 3);
    const rgb = [4.0767416621 * x - 3.3077115913 * y + 0.2309699292 * z, -1.2684380046 * x + 2.6097574011 * y - 0.3413193965 * z, -0.0041960863 * x - 0.7034186147 * y + 1.707614701 * z];
    const [red, green, blue] = rgb.map((n) => Math.min(1, Math.max(0, n)));
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue;
  };
  // [least contrast, color, the grounds it sits on in src/ui]
  const SEEN = [
    [7, "foreground", ["background", "surface", "secondary"]],
    [7, "muted-foreground", ["background", "surface", "secondary"]],
    [7, "primary-foreground", ["primary", "primary-hover"]],
    [7, "secondary-foreground", ["secondary", "secondary-hover"]],
    [7, "danger-foreground", ["danger", "danger-hover"]],
    [7, "danger", ["background"]],
    [7, "tint-foreground", ["tint"]],
    [7, "info-foreground", ["info-surface"]],
    [7, "success-foreground", ["success-surface"]],
    [7, "warning-foreground", ["warning-surface"]],
    [7, "danger-on-surface", ["danger-surface"]],
    [3, "input", ["background", "surface", "secondary"]],
    [3, "focus", ["background", "surface", "secondary"]],
    [3, "primary", ["background", "surface"]],
  ];
  // An app that lists axe's contrast rules as debt has not reached this yet.
  const owes = Object.values(debt.pages ?? {}).some((p) => (p.axe ?? []).some((rule) => rule.startsWith("color-contrast")));
  const values = (name) => {
    const value = tokens.find((t) => t.name === `--color-${name}`)?.value ?? "";
    return [...value.matchAll(pair)][0]?.slice(1) ?? [value, value];
  };
  for (const [least, name, grounds] of owes ? [] : SEEN) {
    for (const under of grounds) {
      for (const [i, theme] of ["light", "dark"].entries()) {
        if (i === 1 && scheme !== "light dark") continue;
        const [a, b] = [luminance(values(name)[i]), luminance(values(under)[i])];
        if (a === undefined || b === undefined) continue;
        const contrast = (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
        if (contrast < least) errors.push(`src/styles/tokens.css: --color-${name} on --color-${under} has ${contrast.toFixed(2)}:1 contrast in the ${theme} theme; it needs ${least}:1`);
      }
    }
  }
  for (const e of errors) console.error(`theme-check: ${e}`);
  process.exit(errors.length ? 1 : 0);
JS
)
bun -e "$script"
