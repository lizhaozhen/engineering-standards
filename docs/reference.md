English | [中文](reference.zh-CN.md)

# Reference

## Files

| File | Purpose |
|---|---|
| [init.sh](../init.sh) | Connects a project |
| [protect.sh](../protect.sh) | Creates the merge rule on GitHub |
| [ruleset.json](../ruleset.json) | The merge rule |
| [.github/workflows/node.yml](../.github/workflows/node.yml) | Shared CI steps |
| [.github/workflows/self-test.yml](../.github/workflows/self-test.yml) | Tests this repository |
| [templates/node/](../templates/node/) | The five files copied into a project |
| [tests/run.sh](../tests/run.sh) | Tests for the scripts and hooks |

Copied into each project:

| File | Behaviour |
|---|---|
| `Makefile` | `make check` runs `lint`, `typecheck`, `test`; `make setup` turns on the push check in a new clone |
| `.githooks/pre-push` | Runs `make check`; a failure stops the push |
| `.claude/settings.json` | Registers the Stop hook |
| `.claude/hooks/check.sh` | Runs `make check` when Claude is about to finish. Failure: exit 2 with the last 40 lines of output. Second attempt: exit 0, to avoid a loop |
| `.github/workflows/quality.yml` | Calls `node.yml@v1` on every pull request |

## init.sh

`init.sh [project-directory]`, default the current directory. It checks everything before writing, and stops with exit 1 and no changes if:

- the directory is missing or is not the root of a git repository
- `package.json` or `package-lock.json` is missing
- an npm script `lint`, `typecheck` or `test` is missing
- one of the five files already exists
- `core.hooksPath` has another value, or a `pre-push` hook exists

Otherwise it copies the files, sets `core.hooksPath` to `.githooks` and runs `make check`. If that check fails, it exits 1 and leaves the files in place. It never commits or pushes.

## CI

`node.yml` runs on Ubuntu with Node.js 24 and a 10-minute limit: `npm ci`, `make check`, `npm run build` if that script exists, then gitleaks 8.30.1 over the whole git history. It has read-only access and needs no secrets. The check is named `quality / check`; the merge rule depends on that exact name.

## Merge rule

On the default branch: no deletion, no force push, changes only through a pull request, `quality / check` passed on an up-to-date branch, and review threads resolved. Nobody can bypass it, including admins; an admin can still edit or delete the rule.

Required approvals are 0, because GitHub does not let authors approve their own pull request. For a team, set it to at least 1 and turn on code owner review.

`protect.sh` changes nothing if `quality.yml` has never passed on the repository or a `protect-main` rule exists.

## Releasing a change

Projects use the `v1` tag. A compatible change: merge it, then move `v1` to the new commit; all projects get it on their next pull request. A breaking change: create `v2` and update projects one by one. Copied template files do not update themselves.

## Tests

```bash
sh tests/run.sh
```

23 checks in temporary repositories: success, each refusal except a missing `package.json`, both hooks passing and failing, and `protect.sh` with a fake `gh`. No network needed.

## Decisions

| Decision | Alternative | Reason |
|---|---|---|
| `make check` as the entry point | Call npm directly | Same command for other languages later |
| `core.hooksPath` | pre-commit, lefthook | Nothing to install |
| Shared workflow | Copy the CI into each project | One place to upgrade |
| Refuse existing files | Merge or overwrite | Never damages a project's own setup |
| gitleaks through Docker | gitleaks-action | No licence key or extra action |

## Security and known gaps

- A public project can only call this workflow if this repository is public. Keep secrets out of it.
- The project's `Makefile`, tests and lint configuration can still be weakened inside a pull request. Read those diffs before merging.
- Actions are pinned to major versions, not commit hashes.

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `workflow was not found` in CI | This repository is not on GitHub, is private, or has no `v1` tag | Publish it and push the tag |
| Push is not checked | New clone without the hook setting | `make setup` |
| `init.sh` says a file already exists | The project has its own version | Merge the template by hand |
| Merge waits for `quality / check` forever | The job or workflow was renamed | Restore the name or change the rule |
| Secret scan fails on an old commit | It scans the whole history | Revoke the secret first, then decide how to clean up |

## Changes

| Version | Change |
|---|---|
| v1 | First version, piloted on [Chess](https://github.com/lizhaozhen/Chess) |
