#!/usr/bin/env bash
# Marks this app's CI checks as required on the default branch of a NEW GitHub repo, with a
# ruleset (so a pull request cannot merge while a check is red or missing). Run it once, right
# after creating the repo and pushing the first CI run. It refuses a repo that is older than a
# week or already has a ruleset or branch protection: changing those is a decision for the owner,
# not a script.
# Usage: scripts/require-checks.sh OWNER/REPO [--job NAME] [--dry-run]
#        scripts/require-checks.sh --status OWNER/REPO
#   --status   say whether GitHub stops a merge with red checks, change nothing
#   --job      the job in .github/workflows/ci.yml that calls react-ci.yml (default: react)
#   --dry-run  print the ruleset it would create, change nothing
# Needs gh, logged in with admin rights on the repo.
set -euo pipefail
repo="" job=react dry=0 status=0
while (($#)); do
  case "$1" in
    --job) job=$2; shift 2 ;;
    --dry-run) dry=1; shift ;;
    --status) status=1; shift ;;
    -*) echo "require-checks: unknown option $1" >&2; exit 2 ;;
    *) repo=$1; shift ;;
  esac
done
[[ $repo =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { echo "usage: scripts/require-checks.sh OWNER/REPO [--job NAME] [--dry-run]" >&2; exit 2; }
command -v gh >/dev/null || { echo "require-checks: gh is not installed" >&2; exit 2; }
# GitHub has no rulesets and no branch protection for a private repo on its free plan: it answers 403 and says so.
if ! rulesets=$(gh api "repos/$repo/rulesets" --jq length 2>&1); then
  if [[ $rulesets == *"HTTP 403"* && $rulesets == *"Upgrade to"* ]]; then
    echo "merge protection: none, and GitHub offers none for $repo on its plan (private). Nothing on GitHub stops a merge with red checks: whoever merges must look at them (gh pr checks)." >&2
  else
    echo "require-checks: cannot read the rulesets of $repo: $rulesets" >&2
  fi
  ((status)) && exit 0
  exit 1
fi
if ((status)); then
  if [[ $rulesets != 0 ]]; then echo "merge protection: $repo has $rulesets ruleset(s); see its Settings, Rules, for the checks they require"
  else echo "merge protection: no ruleset. After the first CI run of a new repo: scripts/require-checks.sh $repo"; fi
  exit 0
fi
created=$(gh api "repos/$repo" --jq .created_at)
branch=$(gh api "repos/$repo" --jq .default_branch)
age=$(( $(date +%s) - $(date -d "$created" +%s) ))
if ((age > 7 * 24 * 3600)); then
  echo "require-checks: $repo is not a new repo (created $created); set required checks by hand" >&2
  exit 1
fi
if [[ $rulesets != 0 ]]; then
  echo "require-checks: $repo already has a ruleset; not touching it" >&2
  exit 1
fi
# 404 means no protection; any other failure (no rights, no network) stops here.
if probe=$(gh api "repos/$repo/branches/$branch/protection" 2>&1); then
  echo "require-checks: $branch on $repo already has branch protection; not touching it" >&2
  exit 1
elif [[ $probe != *"HTTP 404"* ]]; then
  echo "require-checks: cannot read branch protection on $repo: $probe" >&2
  exit 1
fi
# The jobs of react-ci.yml, as GitHub names them when ci.yml's job "$job" calls it.
# 15368 is the GitHub Actions app, so only a run of this repo's workflow can satisfy a check.
ruleset=$(jq -n --arg job "$job" '{
  name: "required checks",
  target: "branch",
  enforcement: "active",
  conditions: { ref_name: { include: ["~DEFAULT_BRANCH"], exclude: [] } },
  rules: [{
    type: "required_status_checks",
    parameters: {
      strict_required_status_checks_policy: false,
      required_status_checks: [("check", "browser", "lighthouse", "commits", "secrets") | { context: "\($job) / \(.)", integration_id: 15368 }]
    }
  }]
}')
if ((dry)); then
  echo "$ruleset"
  exit 0
fi
gh api -X POST "repos/$repo/rulesets" --input - <<<"$ruleset" >/dev/null
echo "require-checks: $repo now requires $(jq -r '[.rules[0].parameters.required_status_checks[].context] | join(", ")' <<<"$ruleset") on $branch"
