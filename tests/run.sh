#!/bin/sh
# Tests init.sh, protect.sh and the installed hooks in throwaway repositories. No network, no real gh.
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$work"' EXIT
failed=0

ok() { # ok "name" expected actual
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected $2, got $3)"; failed=1; fi
}
project() { # project name test-command
  mkdir "$work/$1"; cd "$work/$1" || exit 1
  git init -q -b main; git config user.name t; git config user.email t@example.invalid
  printf '{"scripts":{"lint":"true","typecheck":"true","test":"%s"}}\n' "$2" > package.json
  echo '{}' > package-lock.json
}
init() { sh "$root/init.sh" "$@" >/dev/null 2>&1; echo $?; }
stop_hook() { echo "{\"stop_hook_active\": $1}" | CLAUDE_PROJECT_DIR=$PWD .claude/hooks/check.sh >/dev/null 2>&1; echo $?; }

project good true
ok "init succeeds" 0 "$(init)"
ok "pre-push hook is enabled" .githooks "$(git config core.hooksPath)"
ok "stop hook passes when checks pass" 0 "$(stop_hook false)"
git init -q --bare "$work/remote.git"; git remote add origin "$work/remote.git"
git add -A; git commit -qm one
git push -q origin main >/dev/null 2>&1; ok "push goes through when checks pass" 0 $?
ok "second init refuses" 1 "$(init)"

printf '{"scripts":{"lint":"true","typecheck":"true","test":"false"}}\n' > package.json
git commit -qam two
ok "stop hook blocks when checks fail" 2 "$(stop_hook false)"
ok "stop hook lets the retry stop" 0 "$(stop_hook true)"
git push -q origin main >/dev/null 2>&1; ok "push is blocked when checks fail" 1 $?
ok "remote did not move" "$(git rev-parse HEAD~1)" "$(git --git-dir="$work/remote.git" rev-parse main)"

project failing false
ok "init reports failing checks" 1 "$(init)"

project conflict true
echo mine > Makefile
ok "init refuses to overwrite" 1 "$(init)"
ok "existing file is untouched" mine "$(cat Makefile)"
ok "nothing else was written" no "$([ -e .githooks ] || [ -e .claude ] || [ -e .github ] && echo yes || echo no)"

project noscript true
echo '{"scripts":{"lint":"true"}}' > package.json
ok "init refuses a missing script" 1 "$(init)"

project nolock true; rm package-lock.json
ok "init refuses without package-lock.json" 1 "$(init)"

project oldhook true; echo true > .git/hooks/pre-push
ok "init refuses to replace a pre-push hook" 1 "$(init)"

mkdir "$work/plain"; cd "$work/plain" || exit 1
ok "init refuses outside a git repository" 1 "$(init)"
ok "init refuses a missing directory" 1 "$(init "$work/none")"

# A fake gh: RUNS = successful runs, RULES = existing rules. It records any POST.
mkdir "$work/bin"
cat > "$work/bin/gh" <<'G'
#!/bin/sh
case "$*" in
  "run list"*) echo "$RUNS" ;;
  *"-X POST"*) echo posted > "$POSTED" ;;
  *) echo "$RULES" ;;
esac
G
chmod +x "$work/bin/gh"
protect() { POSTED=$work/posted RUNS=$1 RULES=$2 PATH=$work/bin:$PATH sh "$root/protect.sh" o/r >/dev/null 2>&1; echo $?; }
ok "protect refuses before CI has passed" 1 "$(protect 0 0)"
ok "protect refuses an existing rule" 1 "$(protect 1 1)"
ok "refusals create nothing" no "$([ -e "$work/posted" ] && echo yes || echo no)"
ok "protect creates the rule" 0 "$(protect 1 0)"
ok "protect sent the rule" yes "$([ -e "$work/posted" ] && echo yes || echo no)"

exit $failed
