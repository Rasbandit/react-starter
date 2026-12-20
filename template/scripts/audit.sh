#!/usr/bin/env bash
# Known vulnerabilities (high and critical) in installed packages. Needs the network; CI runs it.
# Debt mode: an advisory the app cannot fix yet goes in debt.json's "audit" with its reason and the
# issue that tracks the fix ({"audit": {"GHSA-...": {"reason": "...", "issue": "#12"}}}). A listed
# advisory that no longer applies fails too, so the list only shrinks.
set -euo pipefail
cd "$(dirname "$0")/.."
report=node_modules/.audit.json
rc=0
bun audit --json > "$report" || rc=$?
((rc <= 1)) || { cat "$report" >&2; exit "$rc"; }
script=$(cat <<'JS'
  const raw = (await Bun.file(process.env.REPORT).text()).trim();
  // No report means bun audit never got the advisories (registry unreachable, no lockfile): fail.
  if (!raw.includes("{")) {
    console.error("audit: bun audit gave no report; it could not fetch the advisories");
    process.exit(1);
  }
  const report = JSON.parse(raw.slice(raw.indexOf("{")));
  const debt = Bun.file("debt.json");
  const ignored = (await debt.exists()) ? ((await debt.json()).audit ?? {}) : {};
  const found = new Map();
  for (const [pkg, advisories] of Object.entries(report)) {
    for (const a of advisories) {
      if (!["high", "critical"].includes(a.severity)) continue;
      found.set(a.url.split("/").pop(), `${pkg}: ${a.title} (${a.severity}, ${a.url})`);
    }
  }
  const errors = [];
  for (const [id, what] of found) {
    if (!(id in ignored)) errors.push(`${what}; upgrade, or list ${id} in debt.json "audit" with a reason and an issue`);
  }
  for (const [id, { reason, issue } = {}] of Object.entries(ignored)) {
    if (!found.has(id)) errors.push(`debt.json: audit.${id} no longer applies; remove it`);
    else if (!reason?.trim() || !issue?.trim()) errors.push(`debt.json: audit.${id} needs a "reason" and an "issue"`);
    else console.error(`audit: ${id} accepted for now (${reason}; ${issue})`);
  }
  for (const e of errors) console.error(`audit: ${e}`);
  process.exit(errors.length ? 1 : 0);
JS
)
REPORT=$report bun -e "$script"
