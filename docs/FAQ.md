# FAQ

## 为什么每个项目一套 bot，而不是一套共享 bot？

L2：每个项目有自己的 `产品-<项目>`/`研发-<项目>`/`评审-<项目>`，bot 的个人记忆和 Home chat 不跨项目。共享的 `产品/研发/评审` 只作模板。

一套共享 bot 也能跑，但个人 `MEMORY.md` 会混；L1 的 `project_chats.py`/`chats.json` 是旧方案，公开仓库已移除。

## 为什么第一个 bot 必须在 Orca UI 创建？

Orca 只允许已有 bot 通过 `bot create --offer` 提案新 bot；没有 bot 时只能 UI 创建。第一个 `小助理` 建好后，其余可以发 offer 卡片。

## 为什么飞书是 DM-only？

最终选择：只给小助理一个 Feishu app，项目 bot 不装 connector；DM 接单后由小助理用 Orca orchestration 转派，结果回当前 DM/线程。群可选，当前未配置。

## 为什么 PC 入口用 Tailscale，而不是 SSH 隧道？

当前唯一 PC 入口是 Tailscale Serve（tailnet-only）。SSH 隧道已停，只作回退：需要重开隧道并新建一个 loopback 环境。Orca/magpie 始终只绑 `127.0.0.1`。

## Claude 报 `Not logged in` 怎么办？

检查 `~/.claude/settings.json` 的 `env` 是否还有：

```json
{"ANTHROPIC_BASE_URL": "http://127.0.0.1:3425", "ANTHROPIC_AUTH_TOKEN": "..."}
```

这两个 key 丢了，Claude Code 就会报 `Not logged in`。状态快照包含 `settings.json`，`bootstrap.sh` 也会保留它们。

## `npm install -g` 报 EACCES？

非 root 用户写 `/usr/lib/node_modules` 失败。`bootstrap.sh` 现在会自动检测并设置 `npm config set prefix "$HOME/.local"`。手动处理：

```bash
npm config set prefix "$HOME/.local"
export PATH="$HOME/.local/bin:$PATH"
npm install -g @anthropic-ai/claude-code@<version>
```

## `claude` 或 `orca-ide` command not found？

用户级安装位于：

- `~/.local/bin/claude`
- `~/.local/orca-server/bin/orca-ide`

非登录 SSH 不会自动加载 `.profile`。新 shell 里加：

```bash
export PATH="$HOME/.local/bin:$HOME/.local/orca-server/bin:$PATH"
```

`verify.sh`、`doctor.sh`、`install-mcp.sh`、`export-config.sh` 已自动前置这两个目录。

## 搜索用哪个？怎么配？

用火山引擎豆包搜索，MCP 名 `doubao-search`，工具 `mcp__doubao-search__web_search`。key 在火山引擎「联网搜索」控制台申请：

```bash
CNB_API_TOKEN=... DOUBAO_SEARCH_API_KEY=... bash scripts/install-mcp.sh
```

MCP 是 user scope，所有 bot 共享，不需要逐 bot 配。验证 `claude mcp list` 显示 `doubao-search ... ✔ Connected`。内置 WebSearch 经第三方模型网关拿不到可用结果，角色 SOUL 已写明只走豆包搜索。

## 怎么升级 / 开自动更新？国内下载 GitHub 慢怎么办？

见 [UPGRADE](UPGRADE.md)。要点：

- Claude Code 和 magpie 用内置自动更新（`claude doctor`、`magpie update auto`）
- Orca 没有内置更新：用 `scripts/orca-autoupdate.sh` + systemd user timer；有 bot 在跑时会跳过，校验 sha256，失败自动回滚
- 国内下载 GitHub release 可在地址前加镜像前缀 `https://gh-proxy.org/`（实测 ~200 KB/s）；下载后必须用官方 sha256 校验；magpie 用 `magpie update mirror https://gh-proxy.org/` 设备份镜像

## 夜间任务为什么没跑？

`nightly-precheck.sh` 没找到任何项目的 `tasks/inbox.md` 里有 `- [ ]` 任务时会跳过整晚。加一条任务，或手动 `automations run <id>`（手动运行不执行 precheck）。

## 夜间任务跑了但没派活？

检查项目 `bots.json` 里的角色是否都在 `bot list` 里。缺失的角色由 `产品-<项目>` 发 offer 卡片（夜间不建 bot，次日请老板批）；批准后跑 `apply-role-souls.sh` + `bot set high`。

## 项目 bot 没有项目身份？

没跑 `apply-role-souls.sh`，或项目目录不存在。项目 bot 的 SOUL 首行应是 `# 产品-<项目>`，并带 `**项目：<项目>（路径）**`。

## 记忆审计报出项目事实？

把内容迁回项目 `memory/`，再让对应 bot 用 `bot memory forget` 清理个人 `MEMORY.md`。共享/模板 bot 不应有项目事实。

## 怎么新增项目？

```bash
bash ~/projects/new-project.sh <项目名> "一句话目标"
```

它会写 `bots.json`（初始只有 `产品`）、`STATUS.md`、`PORTFOLIO.md`；小助理发 `产品-<项目>` 一张创建卡片，批准后 `apply-role-souls.sh` + `bot set high`；`研发`/`评审`/`测试` 由 `产品-<项目>` 按需创建。

## 怎么新增角色？

在 `_roles/` 放 `<role>.md`（建共享 `<role>` bot 作模板可选）；由 `产品-<项目>` 用 `bot create --offer` 发 `<role>-<项目>` 卡片，老板批准后跑 `apply-role-souls.sh` + 在项目 `bots.json` 加 `<role>` 键。`apply` 是按 `_roles/*.md` 泛化的，不需要改脚本。

## 产品 bot 可以自己建 bot 吗？

只能发创建提案：`bot create --offer` 会在产品的 Orca 聊天里放一张卡片，你点 **Create bot** 才生效（卡片不会出现在飞书）。产品只为本项目建 `<role>-<项目>`，默认先提 研发 + 评审，测试等按需；不能建 `产品-*` 或改 `小助理`。批准后产品跑 `apply-role-souls.sh` 并把新 bot 写进 `bots.json`。夜间不建 bot。

## 怎么备份/迁移？

配置用 `export-config.sh` 进私有 Git；状态用 `export-state.sh` age 加密。恢复用 `restore-state.sh`。Orca 账号/Relay、Figma、飞书、首个 bot 需要重做。详见 [BACKUP](BACKUP.md)。

## 为什么没有打包 Orca/magpie/第三方技能？

它们各有自己的许可，且版本/安装方式会变。仓库只放我们自己的脚本和模板；使用者从上游获取。第三方技能包也不随仓库分发。

## 资源要多少？

干净 VM 测试：2C4G、40G 足够。空闲 Orca 约 460–725 MB，magpie 约 200–280 MB；活跃 agent 每个约 160 MB，另加 MCP 客户端。建议同时 ≤2 个 agent，夜间按项目串行。

## bot 能自己合并/发布吗？

不能。编码不合并；评审通过前不合并；合并、push、发布、删除、对外发送必须老板明确同意。

## 支持飞书群吗？

当前不做群，DM-only。群可选但未配置；如果以后启用，只把小助理拉进群，项目 bot 仍不装 Feishu；bot 之间互相 @ 不会触发。