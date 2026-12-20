#!/usr/bin/env bash
# UI kit rules that lint rules cannot say (oxlint bans raw elements, className and style; stylelint
# bans literal values in CSS). Fails when:
# - a file outside src/ui imports @ui-sdk/* (app code uses the components in src/ui);
# - a stylesheet lives anywhere but src/ui/ and src/styles/tokens.css, or a file outside src/ui
#   imports one (?inline and ?raw imports included);
# - a component in src/ui/ is missing from the gallery (src/ui/gallery/);
# - TS or TSX under src/ holds a literal color: hex, a color function or a CSS color name as a
#   whole string (colors live in src/styles/tokens.css).
set -euo pipefail
cd "$(dirname "$0")/.."
mapfile -t files < <(git ls-files -co --exclude-standard | while read -r f; do [[ -f $f ]] && echo "$f"; done)
code=() css=()
for f in "${files[@]}"; do
  case "$f" in
    src/*.ts | src/*.tsx | src/*.js | src/*.jsx | src/*.mts | src/*.mjs) code+=("$f") ;;
    *.css | *.scss | *.sass | *.less | *.styl | *.pcss) css+=("$f") ;;
  esac
done
# CSS named colors (CSS Color 4), matched as a whole string literal.
NAMED="aliceblue|antiquewhite|aqua|aquamarine|azure|beige|bisque|black|blanchedalmond|blue|blueviolet|brown|burlywood|\
cadetblue|chartreuse|chocolate|coral|cornflowerblue|cornsilk|crimson|cyan|darkblue|darkcyan|darkgoldenrod|darkgray|\
darkgreen|darkgrey|darkkhaki|darkmagenta|darkolivegreen|darkorange|darkorchid|darkred|darksalmon|darkseagreen|\
darkslateblue|darkslategray|darkslategrey|darkturquoise|darkviolet|deeppink|deepskyblue|dimgray|dimgrey|dodgerblue|\
firebrick|floralwhite|forestgreen|fuchsia|gainsboro|ghostwhite|gold|goldenrod|gray|green|greenyellow|grey|honeydew|\
hotpink|indianred|indigo|ivory|khaki|lavender|lavenderblush|lawngreen|lemonchiffon|lightblue|lightcoral|lightcyan|\
lightgoldenrodyellow|lightgray|lightgreen|lightgrey|lightpink|lightsalmon|lightseagreen|lightskyblue|lightslategray|\
lightslategrey|lightsteelblue|lightyellow|lime|limegreen|linen|magenta|maroon|mediumaquamarine|mediumblue|\
mediumorchid|mediumpurple|mediumseagreen|mediumslateblue|mediumspringgreen|mediumturquoise|mediumvioletred|\
midnightblue|mintcream|mistyrose|moccasin|navajowhite|navy|oldlace|olive|olivedrab|orange|orangered|orchid|\
palegoldenrod|palegreen|paleturquoise|palevioletred|papayawhip|peachpuff|peru|pink|plum|powderblue|purple|\
rebeccapurple|red|rosybrown|royalblue|saddlebrown|salmon|sandybrown|seagreen|seashell|sienna|silver|skyblue|\
slateblue|slategray|slategrey|snow|springgreen|steelblue|tan|teal|thistle|tomato|turquoise|violet|wheat|white|\
whitesmoke|yellow|yellowgreen"
errors=()
outside=()
for f in "${code[@]}"; do [[ $f == src/ui/* ]] || outside+=("$f"); done
if ((${#outside[@]})); then
  while read -r hit; do
    errors+=("$hit: import ui-sdk only in src/ui; use a component from there (skill: add-component)")
  done < <(grep -nE "(from |import\()[\"']@ui-sdk/" "${outside[@]}" || true)
  while read -r hit; do
    errors+=("$hit: only src/ui imports stylesheets; compose its components instead")
  done < <(grep -nE "[\"'][^\"']+\.(css|scss|sass|less|styl|pcss)(\?[^\"']*)?[\"']" "${outside[@]}" || true)
fi
for f in "${css[@]}"; do
  [[ $f == src/ui/* || $f == src/styles/tokens.css ]] || errors+=("$f: CSS lives in src/ui (components) and src/styles/tokens.css (values) only")
done
for f in src/ui/[A-Z]*.tsx; do
  [[ -e $f && $f != *.test.tsx ]] || continue
  name=$(basename "$f" .tsx)
  grep -qE "from \"\.\./$name\"" src/ui/gallery/*.tsx \
    || errors+=("$f: show $name, with every variant, in the gallery (src/ui/gallery/)")
done
if ((${#code[@]})); then
  while read -r hit; do
    errors+=("$hit: literal color; colors live in src/styles/tokens.css")
  done < <(grep -nE "[\"'\`]#[0-9a-fA-F]{3,8}[\"'\` ]|\b(rgba?|hsla?|oklch|oklab|hwb|lch|lab)\(" "${code[@]}" || true)
  while read -r hit; do
    errors+=("$hit: CSS color name; colors live in src/styles/tokens.css")
  done < <(grep -niwE "[\"'\`]($NAMED)[\"'\`]" "${code[@]}" || true)
fi
for e in "${errors[@]}"; do echo "ui-check: $e" >&2; done
((${#errors[@]} == 0))
