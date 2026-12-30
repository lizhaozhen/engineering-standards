[English](reference.md) | 中文

# 参考

## 文件

| 文件 | 用途 |
|---|---|
| [init.sh](../init.sh) | 接入一个项目 |
| [protect.sh](../protect.sh) | 在 GitHub 上创建合并规则 |
| [ruleset.json](../ruleset.json) | 合并规则 |
| [.github/workflows/node.yml](../.github/workflows/node.yml) | 共用的 CI 步骤 |
| [.github/workflows/self-test.yml](../.github/workflows/self-test.yml) | 测试本仓库 |
| [templates/node/](../templates/node/) | 复制到项目里的五个文件 |
| [tests/run.sh](../tests/run.sh) | 脚本和 hook 的测试 |

复制到每个项目的文件：

| 文件 | 行为 |
|---|---|
| `Makefile` | `make check` 跑 `lint`、`typecheck`、`test`；`make setup` 在新克隆里打开推送检查 |
| `.githooks/pre-push` | 跑 `make check`，失败就停止推送 |
| `.claude/settings.json` | 注册 Stop hook |
| `.claude/hooks/check.sh` | Claude 准备收工时跑 `make check`。失败：退出码 2，并带上最后 40 行输出。第二次：退出码 0，避免死循环 |
| `.github/workflows/quality.yml` | 每个 pull request 调用 `node.yml@v1` |

## init.sh

`init.sh [项目目录]`，默认是当前目录。写入之前先检查所有条件，遇到下面的情况就以退出码 1 停下，不做任何改动：

- 目录不存在，或不是 git 仓库的根目录
- 缺少 `package.json` 或 `package-lock.json`
- 缺少 `lint`、`typecheck` 或 `test` 脚本
- 五个文件里有任何一个已经存在
- `core.hooksPath` 已设成别的值，或已有 `pre-push` hook

否则复制文件，把 `core.hooksPath` 设为 `.githooks`，再跑 `make check`。这一步失败时退出码为 1，文件保留。它不会提交或推送。

## CI

`node.yml` 在 Ubuntu 上用 Node.js 24 运行，上限 10 分钟：`npm ci`、`make check`、`npm run build`（有这个脚本才跑），最后用 gitleaks 8.30.1 扫描整个 git 历史。它只有读权限，不需要密钥。检查名是 `quality / check`，合并规则依赖这个准确的名字。

## 合并规则

对默认分支生效：不能删除，不能强制推送，只能通过 pull request 修改，分支必须是最新的且 `quality / check` 通过，review 讨论必须已解决。包括管理员在内，没有人能绕过；但管理员仍然可以修改或删除规则。

需要的批准人数是 0，因为 GitHub 不允许作者批准自己的 pull request。团队项目应至少设为 1，并开启 code owner 审核。

如果 `quality.yml` 从未在该仓库通过，或已有 `protect-main` 规则，`protect.sh` 不做任何改动。

## 发布改动

项目引用的是 `v1` 标签。兼容的改动：合并后把 `v1` 移到新提交，所有项目在下一个 pull request 时生效。不兼容的改动：新建 `v2`，逐个更新项目。已经复制出去的模板文件不会自动更新。

## 测试

```bash
sh tests/run.sh
```

在临时仓库里做 23 项检查：成功接入、除缺少 `package.json` 外的每种拒绝情况、两个 hook 的通过和失败，以及用假的 `gh` 测试 `protect.sh`。不需要网络。

## 决策

| 决策 | 其他方案 | 原因 |
|---|---|---|
| 入口用 `make check` | 直接调用 npm | 以后支持其他语言时命令不变 |
| `core.hooksPath` | pre-commit、lefthook | 不用安装任何东西 |
| 共用 workflow | 把 CI 复制到每个项目 | 升级只改一处 |
| 遇到已有文件就拒绝 | 合并或覆盖 | 不破坏项目自己的配置 |
| 用 Docker 跑 gitleaks | gitleaks-action | 不需要许可证密钥或额外的 action |

## 安全和已知缺口

- 只有本仓库公开，公开项目才能调用这里的 workflow。不要在这里放密钥。
- 项目里的 `Makefile`、测试和 lint 配置仍可能在 pull request 里被放宽。合并前要看这些 diff。
- Action 固定到主版本号，没有固定到提交哈希。

## 问题排查

| 现象 | 原因 | 解决 |
|---|---|---|
| CI 报 `workflow was not found` | 本仓库不在 GitHub 上、是私有的，或没有 `v1` 标签 | 发布仓库并推送标签 |
| 推送时没有检查 | 新克隆还没设置 hook | `make setup` |
| `init.sh` 提示文件已存在 | 项目有自己的版本 | 手工合并模板 |
| 合并一直等待 `quality / check` | job 或 workflow 改了名 | 恢复名字，或修改规则 |
| 密钥扫描在旧提交上失败 | 它扫描整个历史 | 先吊销密钥，再决定怎么清理 |

## 变更记录

| 版本 | 改动 |
|---|---|
| v1 | 第一版，在 [Chess](https://github.com/lizhaozhen/Chess) 试点 |
