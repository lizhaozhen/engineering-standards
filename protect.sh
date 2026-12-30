#!/bin/sh
# Creates the merge rule on GitHub. Usage: protect.sh OWNER/REPO
# Needs gh, signed in with admin access. Run it after quality.yml has passed on a pull request.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
[ $# -eq 1 ] || { echo "Usage: protect.sh OWNER/REPO" >&2; exit 1; }

passed=$(gh run list -R "$1" --workflow quality.yml --status success --limit 1 --json databaseId --jq length 2>/dev/null) || passed=0
[ "$passed" = 1 ] || { echo "protect.sh: quality.yml has not passed on $1 yet. Nothing was changed." >&2; exit 1; }

existing=$(gh api "repos/$1/rulesets" --jq '[.[] | select(.name == "protect-main")] | length')
[ "$existing" = 0 ] || { echo "protect.sh: $1 already has a protect-main ruleset. Nothing was changed." >&2; exit 1; }

gh api -X POST "repos/$1/rulesets" --input "$here/ruleset.json" --jq '"Created: " + ._links.html.href'
