[English](README.md) | 中文

# engineering-standards

我的 npm 项目共用的一套质量关卡。每个项目用 `init.sh` 接入一次；CI 步骤留在这里，升级只改一处。

```mermaid
flowchart LR
    S[engineering-standards] -->|init.sh 复制模板| L
    S -->|node.yml@v1| C
    S -->|protect.sh| R
    L["1. 本地：make check<br/>Claude 收工前、推送前"] --> C["2. Pull request：<br/>make check、构建、密钥扫描"]
    C --> R["3. 合并规则：<br/>检查不过不能合并"]
    R --> M[主分支]
```

本地检查可以被跳过（`git push --no-verify`）。真正的强制力来自第 2 和第 3 道一起生效。

## 快速开始

需要 git、Node.js、npm 和 make。项目需要有 `package-lock.json`，以及 `lint`、`typecheck`、`test` 三个 npm 脚本。

1. 在项目里新建分支，然后运行：

   ```bash
   ../engineering-standards/init.sh
   ```

2. 提交、推送并新建 pull request，等 `quality / check` 通过。
3. 创建合并规则（需要 [gh](https://cli.github.com/)，并以仓库管理员身份登录）：

   ```bash
   ../engineering-standards/protect.sh OWNER/REPO
   ```

4. 故意推送一个失败的测试，确认 pull request 无法合并。

## 文档

- [参考](docs/reference.zh-CN.md)：文件、准确行为、发布、测试、安全、决策、问题排查

## 状态

版本 1，2026 年 12 月 30 日。只支持 `package.json` 在仓库根目录的 npm 项目，还不支持 Python 和混合仓库。CI workflow 和 `protect.sh` 还没有在真实 GitHub 上运行过。
