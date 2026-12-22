#!/usr/bin/env bash
# Sets up this repo on GitHub and this clone, once: the variables that say where CI runs, and git's hooks. Prints what
# it will change and asks first. It reports whether GitHub stops a merge with red checks, and never changes that.
# Usage: scripts/setup-repo.sh [--heavy LABELS] [--light LABELS] [--lighthouse LABELS]
#   LABELS: runner labels as JSON ('["self-hosted","heavy"]') or ubuntu-latest. Without them a variable that is set
#   stays; a public repo gets ubuntu-latest (free there); a private one must name them, since GitHub's runners cost
#   money there.
# Needs gh, logged in with admin rights on the repo.
set -euo pipefail
cd "$(dirname "$0")/.."
declare -A want=()
while (($#)); do
  case $1 in
    --heavy | --light | --lighthouse)
      [[ -n ${2:-} ]] || { echo "setup-repo: $1 needs runner labels" >&2; exit 2; }
      [[ $2 == ubuntu-latest ]] || jq -e 'type == "string" or (type == "array" and length > 0)' <<<"$2" >/dev/null 2>&1 \
        || { echo "setup-repo: $1 takes JSON such as '[\"self-hosted\",\"heavy\"]', or ubuntu-latest" >&2; exit 2; }
      name=${1#--}
      want[RUNNER_${name^^}]=$2
      shift 2 ;;
    *) echo "setup-repo: unknown option $1" >&2; exit 2 ;;
  esac
done
repo=$(git remote get-url origin | sed -E 's#^(git@[^:]+:|[a-z+]+://([^/@]+@)?[^/]+/)##; s#\.git$##')
visibility=$(gh api "repos/$repo" --jq .visibility)
changes=()
for name in RUNNER_HEAVY RUNNER_LIGHT RUNNER_LIGHTHOUSE; do
  # 404 means the variable is not set; any other failure (no rights, no network) stops here.
  if have=$(gh api "repos/$repo/actions/variables/$name" --jq .value 2>&1); then :
  elif [[ $have == *"HTTP 404"* ]]; then
    # An organization may set it for all its repos.
    have=$(gh api "repos/$repo/actions/organization-variables" --jq ".variables[] | select(.name == \"$name\") | .value" 2>/dev/null) || have=
  else echo "setup-repo: cannot read $name on $repo: $have" >&2; exit 1; fi
  value=${want[$name]:-$have}
  if [[ -z $value && $name != RUNNER_LIGHTHOUSE ]]; then
    if [[ $visibility != public ]]; then
      echo "setup-repo: $repo is $visibility, so name the runners: --heavy LABELS --light LABELS (ubuntu-latest there spends paid minutes)" >&2
      exit 1
    fi
    value=ubuntu-latest
  fi
  if [[ $value == "$have" ]]; then echo "$name: ${have:-not set (the lighthouse job uses RUNNER_HEAVY)}"
  else
    echo "$name: ${have:-not set} -> $value"
    changes+=("$name=$value")
  fi
done
echo "git hooks: lefthook install in $(git rev-parse --show-toplevel)"
scripts/require-checks.sh --status "$repo"
read -rp "Make these changes to $repo and this clone? [y/N] " answer || answer=
[[ $answer == [yY] ]] || { echo "setup-repo: nothing changed"; exit 1; }
for change in ${changes[@]+"${changes[@]}"}; do
  gh variable set "${change%%=*}" --repo "$repo" --body "${change#*=}"
done
PATH=$PWD/node_modules/.bin:$PATH
cd "$(git rev-parse --show-toplevel)"
lefthook install
