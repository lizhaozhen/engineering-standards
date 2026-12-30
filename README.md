English | [中文](README.zh-CN.md)

# engineering-standards

One shared quality gate for my npm projects. A project is connected once with `init.sh`; the CI steps stay here, so an upgrade happens in one place.

```mermaid
flowchart LR
    S[engineering-standards] -->|init.sh copies templates| L
    S -->|node.yml@v1| C
    S -->|protect.sh| R
    L["1. Local: make check<br/>before Claude stops, before push"] --> C["2. Pull request:<br/>make check, build, secret scan"]
    C --> R["3. Merge rule:<br/>failed check blocks merging"]
    R --> M[Main branch]
```

Local checks can be skipped (`git push --no-verify`). Enforcement comes from 2 and 3 together.

## Quick start

Needs git, Node.js, npm and make. The project needs `package-lock.json` and the npm scripts `lint`, `typecheck` and `test`.

1. In the project, on a new branch:

   ```bash
   ../engineering-standards/init.sh
   ```

2. Commit, push and open a pull request. Wait for `quality / check` to pass.
3. Create the merge rule (needs [gh](https://cli.github.com/), signed in as a repository admin):

   ```bash
   ../engineering-standards/protect.sh OWNER/REPO
   ```

4. Push a failing test on purpose and confirm the pull request cannot be merged.

## Docs

- [Reference](docs/reference.md): files, exact behaviour, releases, testing, security, decisions, troubleshooting

## Status

Version 1, 30 December 2026. Only npm projects with `package.json` in the repository root are supported. Python and mixed repositories are not supported yet. The CI workflows and `protect.sh` have not run against real GitHub yet.
