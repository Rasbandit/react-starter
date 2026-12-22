#!/usr/bin/env bash
# Lighthouse budgets (.config/lighthouserc.json) on the built app's home page. Debt mode: the
# assertions debt.json lists under pages["/"].lighthouse are off (each must name a budget there).
# A busy machine is not a regression: when only timings fail (performance score, largest paint, blocking time) and
# the machine was slow (Lighthouse's own speed test of it) or shared (programs waited for a processor for most of the run),
# it measures once more, then fails with "machine busy". Everything else (weight, layout shift, accessibility, ...) does not depend on speed and fails at once.
set -euo pipefail
cd "$(dirname "$0")/.."
script=$(cat <<'JS'
  const { pageDebt } = await import(`${process.cwd()}/tests/support/debt.ts`);
  const rc = await Bun.file(".config/lighthouserc.json").json();
  const off = pageDebt("/").lighthouse ?? [];
  const assertions = rc.ci.assert.assertions;
  const unknown = off.filter((a) => !(a in assertions));
  if (unknown.length) {
    console.error(`lighthouse: debt.json pages["/"].lighthouse names no budget in .config/lighthouserc.json: ${unknown.join(", ")}`);
    process.exit(1);
  }
  for (const a of off) assertions[a] = "off";
  if (off.length) console.error(`lighthouse: off as debt (debt.json): ${off.join(", ")}`);
  await Bun.write("node_modules/.lighthouserc.json", JSON.stringify(rc));
JS
)
bun -e "$script"
# Microseconds so far in which some program waited for a processor (Linux; 0 elsewhere).
pressure=${LIGHTHOUSE_PRESSURE_FILE:-/proc/pressure/cpu}
waited() { sed -n 's/^some .*total=//p' "$pressure" 2>/dev/null | grep . || echo 0; }
measure() { # sets WAITED, the share of the run (percent) in which some program waited
  local before start rc=0
  before=$(waited) start=$(date +%s%6N)
  node_modules/.bin/lhci autorun --config=node_modules/.lighthouserc.json "$@" || rc=$?
  export WAITED=$((100 * ($(waited) - before) / ($(date +%s%6N) - start)))
  return "$rc"
}
# Exits 0 when the failures are timings only and the machine was slow (it prints why), 1 when they are the app's own.
busy=$(cat <<'JS'
  // Lighthouse warns at or under this speed, that its simulated phone is off (SLOW_CPU_BENCHMARK_INDEX_THRESHOLD).
  const SLOW = 1000;
  // Measured: false alarms from 45% up on a shared machine.
  const SHARED = 25;
  const TIMINGS = new Set(["categories:performance", "largest-contentful-paint", "total-blocking-time"]);
  const results = Bun.file(".lighthouseci/assertion-results.json");
  const failed = ((await results.exists()) ? await results.json() : []).filter((r) => !r.passed && r.level === "error");
  const names = failed.map((r) => (r.auditId === "categories" ? `categories:${r.auditProperty}` : r.auditId));
  const speeds = [];
  for await (const f of new Bun.Glob("lhr-*.json").scan({ cwd: ".lighthouseci", dot: true })) {
    speeds.push((await Bun.file(`.lighthouseci/${f}`).json()).environment.benchmarkIndex);
  }
  const speed = speeds.sort((a, b) => a - b)[Math.floor(speeds.length / 2)];
  const waited = Number(process.env.WAITED);
  const machine = `machine speed ${Math.round(speed)} (Lighthouse needs over ${SLOW}), programs waited for a processor ${waited}% of the time (under ${SHARED}% is quiet)`;
  if (!names.length || names.some((n) => !TIMINGS.has(n)) || !(speed <= SLOW || waited >= SHARED)) {
    console.error(`lighthouse: ${machine}`);
    process.exit(1);
  }
  console.error(`lighthouse: machine busy, so this is no proof of a regression: only timings failed (${names.join(", ")}); ${machine}`);
JS
)
passed() { echo "lighthouse: passed; programs waited for a processor $WAITED% of the time" >&2; exit; }
measure "$@" && passed
bun -e "$busy" || exit 1
echo "lighthouse: measuring once more" >&2
measure "$@" && passed
bun -e "$busy" && echo "lighthouse: still busy; run it again on a quiet machine (CI: name one that runs nothing else in RUNNER_LIGHTHOUSE)" >&2
exit 1
