#!/usr/bin/env bash
# Moves the template's tools (template/.config/dev-deps.json, exact versions) to the newest releases that are at least
# 3 days old. Projects get them with `copier update` and `just setup`. Then run ./check.sh and note it in CHANGELOG.md.
# @playwright/test, the ui-sdk and React stay: they move by hand.
set -euo pipefail
cd "$(dirname "$0")"
list=$PWD/template/.config/dev-deps.json
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp template/.config/seeds/bunfig.toml.seed "$tmp/bunfig.toml"
cd "$tmp"
jq '{name: "bump", private: true, trustedDependencies: [], devDependencies: (del(.["@playwright/test"]) | map_values("latest"))}' "$list" > package.json
bun install --silent
for name in $(jq -r '.devDependencies | keys[]' package.json); do
  version=$(jq -r .version "node_modules/$name/package.json")
  jq --arg name "$name" --arg version "$version" '.[$name] = $version' "$list" > new.json && mv new.json "$list"
done
cd - >/dev/null
git diff --stat -- "$list"
