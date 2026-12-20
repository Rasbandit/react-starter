#!/usr/bin/env bash
# UI kit rules that lint rules cannot say (oxlint bans raw elements, className and style; stylelint
# bans literal values in CSS). Fails when:
# - a file outside src/ui imports @ui-sdk/* (app code uses the components in src/ui);
# - a stylesheet lives outside src/ui/ and src/styles/tokens.css, or a file outside src/ui imports one;
# - a component in src/ui/ is missing from the gallery (src/ui/gallery/);
# - TS or TSX under src/ holds a literal color (colors live in src/styles/tokens.css).
set -euo pipefail
cd "$(dirname "$0")/.."
mapfile -t files < <(git ls-files -co --exclude-standard -- src | while read -r f; do [[ -f $f ]] && echo "$f"; done)
code=() css=()
for f in "${files[@]}"; do
  case "$f" in
    *.ts | *.tsx | *.js | *.jsx | *.mts | *.mjs) code+=("$f") ;;
    *.css | *.scss | *.sass | *.less) css+=("$f") ;;
  esac
done
errors=()
outside=()
for f in "${code[@]}"; do [[ $f == src/ui/* ]] || outside+=("$f"); done
if ((${#outside[@]})); then
  while read -r hit; do
    errors+=("$hit: import ui-sdk only in src/ui; use a component from there (skill: add-component)")
  done < <(grep -nE "(from |import\()[\"']@ui-sdk/" "${outside[@]}" || true)
  while read -r hit; do
    errors+=("$hit: only src/ui imports stylesheets; compose its components instead")
  done < <(grep -nE "(from |import\(|^import )[\"'][^\"']+\.(css|scss|sass|less)[\"']" "${outside[@]}" || true)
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
fi
for e in "${errors[@]}"; do echo "ui-check: $e" >&2; done
((${#errors[@]} == 0))
