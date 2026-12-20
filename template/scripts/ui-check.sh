#!/usr/bin/env bash
# UI kit rules that lint rules cannot say (oxlint bans raw elements, className and style; stylelint
# bans literal values in CSS). Comments are skipped. Fails when:
# - a file outside src/ui imports @ui-sdk/* (app code uses the components in src/ui);
# - a stylesheet lives anywhere but src/ui/ and src/styles/tokens.css ("stylesheets"), or a file
#   outside src/ui imports one, ?inline and ?raw imports included ("imports");
# - a component in src/ui/ is missing from the gallery (src/ui/gallery/);
# - TS or JS under src/ holds a literal color ("colors"): hex or a color function in a string, a CSS
#   color name as the value of a color property, or a name no word shares (hotpink) anywhere;
# - a file outside src/ui builds elements around the raw-element ban ("elements"): createElement,
#   the JSX runtime, or a capitalized alias of a banned tag (const Box = "div").
# Debt mode: debt.json's "ui" lists, per kind above in quotes, the files that `origin/main` already
# has which fail it today (`just debt` writes them); a listed file that passes is an error too, so
# the list only shrinks. Usage: ui-check.sh [--list] (--list prints "kind<TAB>file" for just debt).
set -euo pipefail
cd "$(dirname "$0")/.."
script=$(cat <<'JS'
  const files = (await Bun.$`git ls-files -co --exclude-standard`.text()).split("\n").filter(Boolean);
  const exists = await Promise.all(files.map((f) => Bun.file(f).exists()));
  const present = files.filter((_, i) => exists[i]);
  const code = present.filter((f) => /^src\/.*\.(ts|tsx|js|jsx|mts|mjs)$/.test(f));
  const css = present.filter((f) => /\.(css|scss|sass|less|pcss)$/.test(f));
  const inUi = (f) => f.startsWith("src/ui/");
  const debt = (await Bun.file("debt.json").exists()) ? ((await Bun.file("debt.json").json()).ui ?? {}) : {};

  /** The source with each comment blanked out (newlines kept, so line numbers hold). */
  function stripComments(src) {
    let out = "";
    let quote = "";
    for (let i = 0; i < src.length; i++) {
      const c = src[i];
      if (quote) {
        out += c;
        if (c === "\\") out += src[++i] ?? "";
        else if (c === quote) quote = "";
      } else if (c === "/" && src[i + 1] === "/") {
        while (i < src.length && src[i] !== "\n") (out += " "), i++;
        out += src[i] ?? "";
      } else if (c === "/" && src[i + 1] === "*") {
        const end = src.indexOf("*/", i + 2);
        const stop = end === -1 ? src.length : end + 2;
        out += src.slice(i, stop).replace(/[^\n]/g, " ");
        i = stop - 1;
      } else {
        if (c === '"' || c === "'" || c === "`") quote = c;
        out += c;
      }
    }
    return out;
  }

  // CSS named colors (CSS Color 4). WORDS are also everyday words ("red" for a status, "tan" for a
  // tangent): those count only as the value of a color property; the rest count anywhere.
  const WORDS = new Set(
    "aqua azure beige bisque black blue brown chartreuse chocolate coral crimson cyan fuchsia gold gray green grey honeydew indigo ivory khaki lavender lime linen magenta maroon moccasin navy olive orange orchid peru pink plum purple red salmon seashell sienna silver snow tan teal thistle tomato turquoise violet wheat white yellow".split(" "),
  );
  const NAMED =
    "aliceblue antiquewhite aqua aquamarine azure beige bisque black blanchedalmond blue blueviolet brown burlywood cadetblue chartreuse chocolate coral cornflowerblue cornsilk crimson cyan darkblue darkcyan darkgoldenrod darkgray darkgreen darkgrey darkkhaki darkmagenta darkolivegreen darkorange darkorchid darkred darksalmon darkseagreen darkslateblue darkslategray darkslategrey darkturquoise darkviolet deeppink deepskyblue dimgray dimgrey dodgerblue firebrick floralwhite forestgreen fuchsia gainsboro ghostwhite gold goldenrod gray green greenyellow grey honeydew hotpink indianred indigo ivory khaki lavender lavenderblush lawngreen lemonchiffon lightblue lightcoral lightcyan lightgoldenrodyellow lightgray lightgreen lightgrey lightpink lightsalmon lightseagreen lightskyblue lightslategray lightslategrey lightsteelblue lightyellow lime limegreen linen magenta maroon mediumaquamarine mediumblue mediumorchid mediumpurple mediumseagreen mediumslateblue mediumspringgreen mediumturquoise mediumvioletred midnightblue mintcream mistyrose moccasin navajowhite navy oldlace olive olivedrab orange orangered orchid palegoldenrod palegreen paleturquoise palevioletred papayawhip peachpuff peru pink plum powderblue purple rebeccapurple red rosybrown royalblue saddlebrown salmon sandybrown seagreen seashell sienna silver skyblue slateblue slategray slategrey snow springgreen steelblue tan teal thistle tomato turquoise violet wheat white whitesmoke yellow yellowgreen".split(" ");
  const named = new RegExp(`(["'\`])(${NAMED.join("|")})\\1`, "gi");
  const colorProp = /(color|background|fill|stroke|border|outline|shadow|caret|accent|decoration)[\w-]*["'`]?\s*[:=]\s*\{?\s*$/i;
  const literal = /["'`]#[0-9a-fA-F]{3,8}["'` ]|\b(rgba?|hsla?|oklch|oklab|hwb|lch|lab)\(/;
  // The tags oxlint's react/forbid-elements bans: an alias of one would get around it.
  const base = await Bun.file(".config/oxlint.base.json").json();
  const tags = base.rules["react/forbid-elements"][1].forbid.map((f) => f.element);
  const alias = new RegExp(`\\b[A-Z]\\w*\\s*(:[^=\\n]+)?=\\s*([^;\\n]*\\?\\s*)?(["'\`])(${tags.join("|")})\\3`);
  const builder = /\bcreateElement\s*\(|["']react\/jsx(-dev)?-runtime["']/;

  const problems = []; // [kind | null (no debt), file, line, message]
  const add = (kind, file, line, msg) => problems.push([kind, file, line, msg]);
  for (const f of code) {
    const lines = stripComments(await Bun.file(f).text()).split("\n");
    lines.forEach((text, i) => {
      const at = i + 1;
      if (!inUi(f)) {
        if (/(from |import\()["']@ui-sdk\//.test(text)) {
          add(null, f, at, "import ui-sdk only in src/ui; use a component from there (skill: add-component)");
        }
        if (/["'][^"']+\.(css|scss|sass|less|pcss)(\?[^"']*)?["']/.test(text)) {
          add("imports", f, at, "only src/ui imports stylesheets; compose its components instead");
        }
        if (builder.test(text) || alias.test(text)) {
          add("elements", f, at, "build elements with src/ui components, not createElement, the JSX runtime or an alias of a banned tag");
        }
      }
      if (literal.test(text)) add("colors", f, at, "literal color; colors live in src/styles/tokens.css");
      for (const m of text.matchAll(named)) {
        const name = m[2].toLowerCase();
        if (!WORDS.has(name) || colorProp.test(text.slice(0, m.index))) {
          add("colors", f, at, `CSS color name ${m[0]}; colors live in src/styles/tokens.css`);
        }
      }
    });
  }
  for (const f of css) {
    if (!inUi(f) && f !== "src/styles/tokens.css") {
      add("stylesheets", f, 0, "CSS lives in src/ui (components) and src/styles/tokens.css (values) only");
    }
  }
  const gallery = (
    await Promise.all(present.filter((f) => f.startsWith("src/ui/gallery/") && f.endsWith(".tsx")).map((f) => Bun.file(f).text()))
  ).join("\n");
  for (const f of present.filter((p) => /^src\/ui\/[A-Z][^/]*\.tsx$/.test(p) && !p.endsWith(".test.tsx"))) {
    const name = f.slice("src/ui/".length, -".tsx".length);
    if (!gallery.includes(`from "../${name}"`)) add(null, f, 0, `show ${name}, with every variant, in the gallery (src/ui/gallery/)`);
  }

  if (process.argv.includes("--list")) {
    const seen = new Set(problems.filter(([k]) => k).map(([k, f]) => `${k}\t${f}`));
    for (const l of [...seen].sort()) console.log(l);
    process.exit(0);
  }
  const listed = (kind) => new Set(debt[kind] ?? []);
  const errors = problems
    .filter(([kind, file]) => !kind || !listed(kind).has(file))
    .map(([, file, line, msg]) => `${file}${line ? `:${line}` : ""}: ${msg}`);
  for (const [kind, list] of Object.entries(debt)) {
    for (const file of list) {
      if (!problems.some(([k, f]) => k === kind && f === file)) {
        errors.push(`debt.json: ui.${kind} lists ${file}, which passes now; remove it`);
      }
    }
  }
  for (const e of errors) console.error(`ui-check: ${e}`);
  process.exit(errors.length ? 1 : 0);
JS
)
bun -e "$script" -- "$@"
