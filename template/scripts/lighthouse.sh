#!/usr/bin/env bash
# Lighthouse budgets (.config/lighthouserc.json) on the built app's home page. Debt mode: the
# assertions debt.json lists under pages["/"].lighthouse are off (each must name a budget there).
set -euo pipefail
cd "$(dirname "$0")/.."
script=$(cat <<'JS'
  const rc = await Bun.file(".config/lighthouserc.json").json();
  const debt = Bun.file("debt.json");
  const off = (await debt.exists()) ? ((await debt.json()).pages?.["/"]?.lighthouse ?? []) : [];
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
node_modules/.bin/lhci autorun --config=node_modules/.lighthouserc.json "$@"
