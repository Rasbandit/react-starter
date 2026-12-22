#!/usr/bin/env bash
# The gates only work when something runs them. Fails when:
# - git's hooks are not installed (skipped in CI, which commits nothing);
# - react-ci.yml is pinned to another starter commit than the one this app was rendered from (_commit in
#   .copier-answers.yml);
# - the app is a subfolder and a file at the repo root does not wire it in: lefthook.yml, a workflow that calls
#   react-ci.yml, .github/dependabot.yml, .claude/settings.json. The repo owns those, so `copier update` cannot bring
#   them; .config/root/ holds a complete one of each.
# Usage: wiring-check.sh                    check all of it
#        wiring-check.sh --hooks-installed  the hooks only (Claude's SessionStart hook)
#        wiring-check.sh --write            `just wire`: add the root files that do not exist; it changes no file that does
set -euo pipefail
cd "$(dirname "$0")/.."
root=$(git rev-parse --show-toplevel)
# The starter's own CI renders an app into demo/, where nothing is wired.
[[ ! -e $root/template/scripts/wiring-check.sh ]] || { echo "wiring: skipped inside the starter"; exit 0; }
answer() { sed -n "s/^$1: *['\"]\{0,1\}\([^'\"]*\).*/\1/p" .copier-answers.yml; }
dir=$(answer repo_subdir)
here=$(git rev-parse --show-prefix)
here=${here%/}
if [[ ${here:-.} != "$dir" ]]; then
  echo "wiring: .copier-answers.yml says repo_subdir: $dir, but the app is in ${here:-.}; correct it with: uvx copier update -d repo_subdir=${here:-.}" >&2
  exit 1
fi
status=0
hook=$(git rev-parse --path-format=absolute --git-path hooks/pre-commit)
if [[ ${CI:-} != true ]] && ! grep -qs lefthook "$hook"; then
  echo "wiring: git's hooks are not installed; run: (cd $root && lefthook install)" >&2
  status=1
fi
[[ ${1:-} != --hooks-installed ]] || exit "$status"

if [[ ${1:-} == --write ]]; then
  [[ $dir != . ]] || { echo "wire: the app is the whole repo; its root files come with copier update"; exit 0; }
  put() { # put SOURCE TARGET: TARGET is relative to the repo root
    if [[ -e $root/$2 ]]; then
      echo "wire: $2 exists; merge $dir/.config/root/$1 into it by hand if just wiring names it"
    else
      install -D -m 644 ".config/root/$1" "$root/$2"
      echo "wire: added $2"
    fi
  }
  put lefthook.yml lefthook.yml
  put dependabot.yml .github/dependabot.yml
  put claude-settings.json .claude/settings.json
  if grep -qsE "^ *working-directory: ['\"]?$dir/?['\"]?( |$)" "$root"/.github/workflows/*.y*ml; then
    echo "wire: a workflow already runs in $dir"
  else
    put workflow.yml ".github/workflows/$(answer project_name).yml"
  fi
  echo "wire: then run (cd $root && lefthook install), and just wiring"
  exit 0
fi

script=$(cat <<'JS'
  import { Glob } from "bun";
  const { ROOT, DIR, COMMIT } = process.env;
  const errors = [];
  const text = async (f) => ((await Bun.file(`${ROOT}/${f}`).exists()) ? await Bun.file(`${ROOT}/${f}`).text() : undefined);
  const yaml = async (f) => {
    const t = await text(f);
    try {
      return t === undefined ? undefined : (Bun.YAML.parse(t) ?? {});
    } catch (e) {
      errors.push(`${f} is not valid YAML: ${e.message}`);
      return undefined;
    }
  };
  const app = DIR === "." ? "" : DIR;
  const clean = (p) => String(p ?? ".").replace(/^\.?\/+|\/+$/g, "").replace(/^\.$/, "");
  const model = (f) => (app ? `: just wire adds one, or see ${app}/.config/root/${f}` : "");

  const calls = [];
  for (const f of new Glob(".github/workflows/*.{yml,yaml}").scanSync({ cwd: ROOT, dot: true })) {
    for (const job of Object.values((await yaml(f))?.jobs ?? {})) {
      const pin = /\/react-ci\.yml@(.+)$/.exec(job?.uses ?? "")?.[1];
      if (pin && clean(job.with?.["working-directory"]) === app) calls.push({ f, pin });
    }
  }
  if (!calls.length) errors.push(`no workflow calls the starter's react-ci.yml for ${DIR}, so CI runs none of these gates${model("workflow.yml")}`);
  // copier writes a short hash, or <tag>-<n>-g<hash> once the starter has tags.
  const from = /(?:^|-g)([0-9a-f]{7,40})$/.exec(COMMIT)?.[1];
  for (const { f, pin } of calls) {
    if (from && !pin.startsWith(from)) errors.push(`${f} pins react-ci.yml to ${pin}, but the app was rendered from ${from}; pin that commit (its full hash)`);
  }

  if (app) {
    const hooks = (await yaml("lefthook.yml")) ?? (await yaml("lefthook.yaml")) ?? (await yaml(".lefthook.yml"));
    if (![hooks?.extends ?? []].flat().some((p) => clean(p) === `${app}/lefthook.yml`)) {
      errors.push(`the root lefthook.yml does not extend ${app}/lefthook.yml, so commits and pushes skip the app's checks${model("lefthook.yml")}`);
    }

    const updates = ((await yaml(".github/dependabot.yml")) ?? (await yaml(".github/dependabot.yaml")))?.updates ?? [];
    const own = updates.find((u) => u["package-ecosystem"] === "bun" && [u.directory ?? [], u.directories ?? []].flat().some((d) => clean(d) === app));
    if (!own) errors.push(`.github/dependabot.yml has no bun entry for /${app}, so nothing updates its packages${model("dependabot.yml")}`);
    else {
      const ignored = (own.ignore ?? []).map((i) => i["dependency-name"]);
      const names = Object.keys({ ...(await Bun.file(".config/deps.json").json()), ...(await Bun.file(".config/dev-deps.json").json()) });
      const open = names.filter((n) => !ignored.some((p) => new Glob(p ?? "").match(n)));
      if (open.length) errors.push(`.github/dependabot.yml: the /${app} entry must ignore the packages the template sets the version of (its updates would fail deps-check): ${open.join(", ")}${model("dependabot.yml")}`);
    }

    const settings = JSON.parse((await text(".claude/settings.json")) ?? "{}");
    const events = settings.hooks ?? {};
    const denied = settings.permissions?.deny ?? [];
    const open = (await Bun.file(".config/root/claude-settings.json").json()).permissions.deny.filter((rule) => !denied.includes(rule));
    if (open.length) errors.push(`the root .claude/settings.json does not deny skipping the git hooks: ${open.join(", ")}${model("claude-settings.json")}`);
    for (const [event, file] of [["PreToolUse", "require-brief.sh"], ["PostToolUse", "format-file.sh"], ["Stop", "lint-changed.sh"], ["SubagentStop", "lint-changed.sh"]]) {
      const commands = (events[event] ?? []).flatMap((m) => m.hooks ?? []).map((h) => h.command ?? "");
      if (!commands.some((c) => c.includes(`/${app}/.claude/hooks/${file}`))) {
        errors.push(`the root .claude/settings.json does not run ${app}/.claude/hooks/${file} on ${event}, so an agent started at the root skips it${model("claude-settings.json")}`);
      }
    }
  }
  for (const e of errors) console.error(`wiring: ${e}`);
  process.exit(errors.length ? 1 : 0);
JS
)
ROOT=$root DIR=$dir COMMIT=$(answer _commit) bun -e "$script" || status=1
exit "$status"
