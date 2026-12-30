#!/bin/sh
# Connects one npm project to the shared quality gate.
# Usage: init.sh [project-directory]   (default: current directory)
# Every precondition is checked before the first file is written.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
templates="$here/templates/node"
files="Makefile .githooks/pre-push .claude/hooks/check.sh .claude/settings.json .github/workflows/quality.yml"

stop() { echo "init.sh: $*" >&2; echo "Nothing was changed." >&2; exit 1; }

cd "${1:-.}" 2>/dev/null || stop "no such directory: $1"
[ "$(git rev-parse --show-toplevel 2>/dev/null)" = "$(pwd -P)" ] || stop "run this on the root of a git repository"
[ -f package.json ] || stop "no package.json: only npm projects are supported so far"
[ -f package-lock.json ] || stop "no package-lock.json: CI needs it for npm ci"

for script in lint typecheck test; do
  node -e 'process.exit(require("./package.json").scripts?.[process.argv[1]] ? 0 : 1)' "$script" ||
    stop "package.json has no \"$script\" script: add it first"
done
for file in $files; do
  [ ! -e "$file" ] || stop "$file already exists: merge it by hand"
done
current=$(git config core.hooksPath || true)
[ -z "$current" ] || [ "$current" = .githooks ] || stop "core.hooksPath is already $current"
[ ! -e "$(git rev-parse --git-path hooks)/pre-push" ] || stop "a pre-push hook already exists"

for file in $files; do
  mkdir -p "$(dirname "$file")"
  cp -p "$templates/$file" "$file"
  echo "added $file"
done
git config core.hooksPath .githooks

echo "Running make check..."
if make check; then
  echo "Done. Next: commit, open a pull request, then run protect.sh once CI has passed."
else
  echo "The files are in place, but make check fails. Fix that before committing." >&2
  exit 1
fi
