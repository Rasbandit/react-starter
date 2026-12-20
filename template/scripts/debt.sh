#!/usr/bin/env bash
# Debt mode: adopt the strict gates in an existing app. What each file fails today is listed for that
# file only (entries already there are kept): lint rules in oxlint-debt.json, knip's findings in
# .knip-suppressions.json, unformatted files in .prettierignore (oxfmt and the format hooks skip
# them), CSS rules under "stylelint" and UI kit rules under "ui" in debt.json. Then those gates
# pass, new files get every rule (`just config-check` takes only files `origin/main` already has),
# and each entry can be paid off one at a time. Browser and audit debt are written by hand, with a
# reason (README: debt mode).
set -euo pipefail
cd "$(dirname "$0")/.."
report=node_modules/.oxlint-report.json
rc=0
oxlint --type-aware -f json > "$report" || rc=$?
((rc <= 1)) || exit "$rc" # 1 means lint errors were found, which is the point here
script=$(cat <<'JS'
  const report = await Bun.file(process.env.REPORT).json();
  const debt = await Bun.file("oxlint-debt.json").json();
  const files = new Map();
  for (const o of debt.overrides ?? []) {
    for (const rule of Object.keys(o.rules)) {
      files.set(rule, new Set([...(files.get(rule) ?? []), ...o.files]));
    }
  }
  const hits = new Map();
  for (const d of report.diagnostics) {
    const m = /^([\w-]+)\(([\w-]+)\)$/.exec(d.code ?? "");
    if (!m || d.severity !== "error") continue;
    const rule = `${m[1]}/${m[2]}`;
    files.set(rule, (files.get(rule) ?? new Set()).add(d.filename));
    hits.set(rule, (hits.get(rule) ?? 0) + 1);
  }
  const overrides = [...files.keys()].sort().map((rule) => ({
    files: [...files.get(rule)].sort(),
    rules: { [rule]: "off" },
  }));
  await Bun.write("oxlint-debt.json", `${JSON.stringify({ overrides }, null, 2)}\n`);
  for (const [rule, n] of [...hits].sort()) console.error(`debt: ${rule}: ${n} hits in ${files.get(rule).size} files`);
JS
)
REPORT=$report bun -e "$script"
oxfmt oxlint-debt.json
knip --treat-config-hints-as-errors --include-entry-exports --suppress-all
[[ ! -e .knip-suppressions.json ]] || oxfmt .knip-suppressions.json
# Unformatted files: formatting them would mark every line changed (and fail coverage-changed).
mapfile -t unformatted < <(oxfmt --list-different . || true)
if ((${#unformatted[@]})); then
  { [[ ! -e .prettierignore ]] || cat .prettierignore; printf '%s\n' "${unformatted[@]}"; } | sort -u > .prettierignore.tmp
  mv .prettierignore.tmp .prettierignore
fi
stylelint --allow-empty-input -f json -o node_modules/.stylelint-report.json 'src/**/*.css' >/dev/null || true
scripts/ui-check.sh --list > node_modules/.ui-report.tsv
script=$(cat <<'JS'
  const file = Bun.file("debt.json");
  const debt = (await file.exists()) ? await file.json() : {};
  const cwd = `${process.cwd()}/`;
  const css = new Map(Object.entries(debt.stylelint ?? {}).map(([r, fs]) => [r, new Set(fs)]));
  for (const { source, warnings } of await Bun.file("node_modules/.stylelint-report.json").json()) {
    for (const { rule } of warnings) {
      if (rule === "CssSyntaxError") continue; // a parse error is fixed, not listed
      css.set(rule, (css.get(rule) ?? new Set()).add(source.replace(cwd, "")));
    }
  }
  const ui = {};
  for (const line of (await Bun.file("node_modules/.ui-report.tsv").text()).split("\n").filter(Boolean)) {
    const [kind, f] = line.split("\t");
    (ui[kind] ??= []).push(f);
  }
  const sorted = (m) => Object.fromEntries([...m].sort().map(([k, v]) => [k, [...v].sort()]));
  const next = { ...debt, stylelint: sorted(css), ui: sorted(Object.entries(ui)) };
  for (const k of ["stylelint", "ui"]) if (!Object.keys(next[k]).length) delete next[k];
  if (Object.keys(next).length || (await file.exists())) await Bun.write("debt.json", `${JSON.stringify(next, null, 2)}\n`);
JS
)
bun -e "$script"
[[ ! -e debt.json ]] || oxfmt debt.json
echo "debt: $(jq '.overrides | length' oxlint-debt.json) lint rules listed in oxlint-debt.json" >&2
[[ ! -e .prettierignore ]] || echo "debt: $(wc -l < .prettierignore) unformatted files listed in .prettierignore" >&2
[[ ! -e debt.json ]] || echo "debt: debt.json lists $(jq '[.stylelint // {}, .ui // {} | .[] | length] | add // 0' debt.json) CSS and UI kit entries" >&2
