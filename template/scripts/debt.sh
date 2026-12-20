#!/usr/bin/env bash
# Debt mode: adopt the strict gates in an existing app. Each lint rule a file fails today is turned
# off for that file only, in oxlint-debt.json (entries already there are kept), and knip's current
# findings are recorded in .knip-suppressions.json. Then `just lint` and `just unused` pass, new
# files get every rule, and each debt entry can be paid off one at a time.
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
echo "debt: $(jq '.overrides | length' oxlint-debt.json) lint rules listed in oxlint-debt.json" >&2
