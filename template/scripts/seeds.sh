#!/usr/bin/env bash
# Project-owned files the template's code needs (the tokens, the page list, the size budget, the
# taste doc) start from the seeds in .config/seeds/. `copier update` never writes a project-owned
# file, so a project made before a seed existed gets it here instead. The same goes for the lines
# of .config/gitignore: each one the project's .gitignore lacks is added to it.
# Usage: seeds.sh          copy each missing seed into place (just setup runs this)
#        seeds.sh --check  fail and list the missing ones
set -euo pipefail
cd "$(dirname "$0")/.."
missing=()
while read -r seed; do
  f=${seed#.config/seeds/}
  f=${f%.seed}
  [[ -e $f ]] && continue
  if [[ ${1:-} == --check ]]; then
    missing+=("$f")
  else
    install -D -m 644 "$seed" "$f"
    echo "seeds: added $f (project-owned from now on)"
  fi
done < <(find .config/seeds -type f -name '*.seed' | sort)

# An appended line must start on its own line, even when the file ends without a newline.
if [[ ${1:-} != --check && -s .gitignore && -n $(tail -c1 .gitignore) ]]; then echo >> .gitignore; fi
while read -r line; do
  [[ -z $line || $line == '#'* ]] && continue
  grep -qxF -- "$line" .gitignore 2>/dev/null && continue
  if [[ ${1:-} == --check ]]; then
    missing+=(".gitignore: $line")
  else
    printf '%s\n' "$line" >> .gitignore
    echo "seeds: added $line to .gitignore"
  fi
done < .config/gitignore
if ((${#missing[@]})); then
  echo "project files missing (run 'just setup' to add them from .config/seeds): ${missing[*]}" >&2
  exit 1
fi
