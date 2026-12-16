# 备份、恢复、迁移

## 三层

| 层 | 内容 | 存放 |
|---|---|---|
| 1. 声明式配置 | 项目模板、角色 SOUL、TEAM、systemd、Claude settings（token 脱敏）、MCP 定义、bot/automation 定义 | 私有 Git |
| 2. 状态快照 | Orca 状态库、bot 家目录、Claude 凭据/会话/`settings.json`、magpie 配置与密钥 | age 加密 → COS/另一台机器 |
| 3. 整机兜底 | 云硬盘快照 | 云平台 |

## 配置归档（可进 Git）

```bash
OUT=$HOME/orca-backups bash scripts/export-config.sh
```

包含：`~/projects`、bot 的 SOUL/MEMORY/memory、`~/.claude/skills`、脱敏后的 `settings.json`、MCP 定义、systemd unit、bot/automation JSON、版本。

不含：Orca 状态库、会话、真实 token、`~/.claude.json` 原文。

## 状态快照（必须加密）

```bash
sudo apt-get install -y age
age-keygen -o ~/orca-backup.agekey      # 在你自己电脑上，私钥离线
age-keygen -y ~/orca-backup.agekey      # 公钥 age1...
# 服务器：
AGE_RECIPIENT=age1... bash scripts/export-state.sh
```

包含：`~/.config/orca`、`~/.orca`、`~/.claude/.credentials.json`、`~/.claude.json`、`~/.claude/settings.json`、可选 `~/.claude/projects`、`~/.config/magpie`（排除 runtimes/icons/conversations/logs）。

脚本会短暂停/起两个用户服务，保证 SQLite 一致。**包里含 token/OAuth/凭据，必须加密，私钥不要放服务器。**

恢复：

```bash
AGE_IDENTITY=~/orca-backup.agekey bash scripts/restore-state.sh state-*.tar.gz.age
bash scripts/verify.sh
```

## magpie 自己的备份

```bash
~/.local/bin/magpie backup --sign-ins --agent-settings ~/orca-backups/magpie-$(date +%F).magpie
~/.local/bin/magpie restore ~/orca-backups/magpie-YYYY-MM-DD.magpie
```

它包含 providers、keys、settings、profiles、agent models、library、usage；`--sign-ins` 连订阅/插件登录一起封。

## 异地存放

- 腾讯 COS / 另一台机器：`coscli cp`、`rclone copy`、`rsync`。
- 或 restic（加密+去重+增量）：
  ```bash
  sudo apt-get install -y restic
  export RESTIC_REPOSITORY=s3:https://cos.ap-<region>.myqcloud.com/<bucket>/orca
  export RESTIC_PASSWORD='...'   # 放密码管理器
  restic init
  restic backup ~/projects ~/.config/orca ~/.orca ~/.claude ~/.config/magpie \
    --exclude '~/.config/magpie/runtimes' --exclude '~/.config/magpie/icons' \
    --exclude '~/.config/magpie/gateway-conversations'
  ```
- 每周云硬盘快照。

## 恢复后必须重做

| 项目 | 原因 |
|---|---|
| Orca 账号登录 / 手机 Relay | 凭据与机器绑定 |
| 第一个 bot | Orca 只允许 UI 创建 |
| 其余 bot / SOUL | bot ID 不跨机器；用 offer 卡片 + `apply-role-souls.sh` |
| 夜间自动化 | 绑定 botId/workspaceId；用 `create-nightly-automation.sh` 重建 |
| Figma OAuth / 飞书 connector | 浏览器/扫码 |
| 模型供应商 key | 用户提供 |

## 升级

1. 备份配置 + 状态，打 Git tag。
2. 一次只升一个组件。
3. `scripts/verify.sh` + 派活 smoke test。

**Orca**：停服务 → 保留旧 `/opt` 或 `~/.local/orca-server` → 解压新版本 → 启动 → 验证。升级前备份 `~/.config/orca`。

**Claude Code**：`npm i -g @anthropic-ai/claude-code@<version>`；可回滚。

**magpie**：`magpie backup` → `magpie update` → 重启 → 验证模型。

**Node/bun**：升级可能破坏 magpie unit 里的 bun 路径；先备份 + 测试。

## 关键设置

`~/.claude/settings.json` 的 `ANTHROPIC_BASE_URL` 和 `ANTHROPIC_AUTH_TOKEN` 必须保留；丢了两项，Claude Code 会 “Not logged in”。状态快照包含该文件；恢复后检查 `verify.sh` 的 settings keys。

## 密钥清单

- `CNB_API_TOKEN`、`DOUBAO_SEARCH_API_KEY`（`~/.claude.json` MCP env）
- `~/.claude/.credentials.json`（Figma OAuth）
- `~/.config/magpie/web-key`、`caller-keys.json`、`logins.json`、`plugin-auth.json`
- Orca `~/.config/orca/*` 凭据、`~/.orca/orcad-secret-store-*.json`
- 飞书应用 secret（接 connector 后）
- SSH 私钥（不在仓库）

放密码管理器；age 私钥离线；不要把密钥写进项目 `memory/` 或 Git。