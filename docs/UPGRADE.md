# 升级与自动更新

适用范围：按 bootstrap 装的 Linux 服务器（Orca + Claude Code + magpie）。

原则：**一次只升一个组件**；升级前留回滚点；升级后跑 `scripts/verify.sh` + 一条模型调用确认。

## 一览

| 组件 | 自动更新 | 查看状态 | 手动触发 |
|---|---|---|---|
| Claude Code | 内置，默认开启 | `claude doctor` → `Auto-updates: enabled` | `claude update` 或 `npm i -g @anthropic-ai/claude-code@<version>` |
| magpie | 内置，默认开启（每 6h） | `magpie update auto` / `magpie update channel` | `magpie update`（装最新并让运行中的 gateway 重启到新版） |
| Orca server | 无内置；用本仓库 `scripts/orca-autoupdate.sh` + systemd user timer | `systemctl --user list-timers orca-autoupdate.timer`；日志 `~/.config/orca/update.log` | `bash scripts/orca-autoupdate.sh` |

升级 Orca 会短暂停 `orca-serve.service`：**正在进行的 bot 会话/自动化会中断**；空闲 bot、记忆（`~/.orca/bots`）、项目目录（`~/projects`）、`~/.claude`、magpie 配置都不受影响。自动更新脚本检测到有 Claude agent 进程在跑时会跳过本次。

## GitHub 国内镜像

国内服务器直连 GitHub release（`release-assets.githubusercontent.com`）可能只有 ~10 KB/s（70 MB 要 2 小时并超时）。可以用**前缀式镜像**：把 `https://github.com/...` 原样拼在镜像域名后面。

```text
https://gh-proxy.org/https://github.com/<owner>/<repo>/releases/download/<tag>/<file>
```

实测（2026-12-19，腾讯云国内服务器下载 Orca `orca-server-linux-x64.tar.gz`，70 MB）：

| 镜像 | 结果 |
|---|---|
| **`gh-proxy.org`** | **~200 KB/s，完整下载 5m49s，sha256 与官方一致（推荐）** |
| `gh-proxy.com` | ~26–43 KB/s，可用但慢 |
| `ghproxy.cfd` | ~18 KB/s |
| `ghfast.top`、`ghproxy.net`、`gh.llkk.cc`、`github.moeyy.xyz`、`hub.gitmirror.com`、`ghproxy.cc`、`mirror.ghproxy.com` | 连不上/超时 |
| `ghproxy.imciel.com` | 403 |
| `ghfile.geekertao.top` | 429 |
| 直连 GitHub | ~10 KB/s |

注意：

- 镜像是第三方加速服务，只用于**传输**；**必须用官方 sha256 校验**（Orca 的 `orca-server-sha256sums.txt`；magpie 用 usemagpie.ai 的校验和）。校验不过不要安装。
- 镜像可用性会变；脚本和 magpie 都支持更换前缀。
- Orca 官方没有国内镜像，这是社区加速地址。
- 如果本机（如 Windows）有代理：本地下载 tarball → `scp` 到服务器 `~/orca-updates/<tag>/`（放 `orca-server-linux-x64.tar.gz` 和 `orca-server-sha256sums.txt` 两个文件），脚本会优先用缓存。实测走代理约 8 秒下完 70 MB。
- 校验和也可以用 GitHub API 的 asset `digest`（`sha256:...`）对照，例如 `https://api.github.com/repos/stablyai/orca/releases/latest`。

magpie 设置镜像（它优先从 `usemagpie.ai` 下载，GitHub 只是后备）：

```bash
magpie update mirror https://gh-proxy.org/   # 设置
magpie update mirror                          # 查看当前
magpie update mirror off                      # 恢复默认（走 GitHub）
```

设置后 GitHub 后备走镜像，校验仍是 usemagpie.ai 的校验和。

## Claude Code

内置自动更新默认开启。`claude doctor` 会显示：

```text
Running: npm-global (x.y.z)
Auto-updates: enabled
Auto-update channel: latest
```

- 手动升级：`claude update`（npm 全局安装时等价 `npm i -g @anthropic-ai/claude-code@<version>`；`node_modules` 属当前用户时不需要 sudo）
- 关闭自动更新：在 `~/.claude/settings.json` 的 `env` 里加 `"DISABLE_AUTOUPDATER": "1"`
- 升级后重启 `systemctl --user restart orca-serve.service`，让 bot 新会话立即用新版（可选）
- 回滚：`npm i -g @anthropic-ai/claude-code@<旧版本>`

## magpie

内置自动更新，默认开启（stable 渠道，每 6 小时检查并下载）。`magpie update` 会安装最新版并让运行中的 gateway 重启到新版。

```bash
export PATH="$HOME/.local/bin:$PATH"
magpie update auto                     # 查看
magpie update auto on download 6h      # 当前默认：每 6h 检查并下载
magpie update auto on notify 6h        # 只提醒，不下载
magpie update auto off                 # 关闭自动
magpie update channel stable           # stable | daily | every
magpie update check                    # 只看有没有新版
magpie update                          # 手动升级并重启
magpie backup --sign-ins --agent-settings ~/magpie-backup-$(date +%F).sealed
```

`magpie backup` 会提示设置口令；回滚用 `magpie restore <文件>`。

## Orca server

Orca 没有内置更新命令。升级 = 停 `orca-serve.service` → 替换程序目录 → 启动。官方 GitHub release 提供：

- `orca-server-linux-x64.tar.gz`
- `orca-server-sha256sums.txt`

仓库里的 `scripts/orca-autoupdate.sh` 做这些事：

1. 读 `$ORCA_DIR/VERSION`，查 GitHub API `stablyai/orca` 最新 release；版本相同或本地更新则退出
2. 有新版且**有 Claude agent 进程在跑就跳过**（下个周期再试）
3. 下载顺序：`~/orca-updates/<tag>/` 缓存 → 镜像（默认 `https://gh-proxy.org/`）→ 直连 GitHub
4. 用 `orca-server-sha256sums.txt` 校验 sha256，不通过则退出（不动服务）
5. 停 `orca-serve`；把 `~/.config/orca` 打包到 `~/orca-backups/orca-config-pre-<旧版本>.tar.gz`（0600）
6. 旧目录改名备份 → 复制新目录 → 启动
7. 验证：服务 active、`--version` 等于新版、`bot list` 与 `automations list` 可读；失败自动回滚旧目录
8. 成功删除旧目录备份；日志追加到 `~/.config/orca/update.log`；`flock` 防止并发

手动跑一次（bootstrap 默认装在 `~/.local/orca-server`，用户所有，无需 sudo）：

```bash
bash scripts/orca-autoupdate.sh
```

如果 Orca 在 root 所有的 `/opt/orca-server`（手工安装的情况）：

```bash
ORCA_DIR=/opt/orca-server ORCA_SUDO="sudo -n" bash scripts/orca-autoupdate.sh
```

可覆盖的环境变量：

| 变量 | 默认 | 说明 |
|---|---|---|
| `ORCA_DIR` | `$HOME/.local/orca-server` | Orca 安装目录 |
| `ORCA_SERVICE` | `orca-serve.service` | systemd user service |
| `ORCA_UPDATE_MIRROR` | `https://gh-proxy.org/` | 镜像前缀；置空则只走直连 |
| `ORCA_UPDATE_CACHE` | `$HOME/orca-updates` | 缓存目录；`<tag>/orca-server-linux-x64.tar.gz` + `orca-server-sha256sums.txt` |
| `ORCA_BACKUP_DIR` | `$HOME/orca-backups` | 升级前状态 tar |
| `ORCA_SUDO` | 空 | 目录属 root 时用 `sudo -n` |
| `ORCA_UPDATE_LOG` | `~/.config/orca/update.log` | 日志 |

### 定时运行（systemd user timer）

按 skill 安装路径 `~/.claude/skills/orca-bot-farm` 为例（换成你的实际 clone 路径）：

```ini
# ~/.config/systemd/user/orca-autoupdate.service
[Unit]
Description=Orca server auto-update from GitHub releases

[Service]
Type=oneshot
ExecStart=%h/.claude/skills/orca-bot-farm/scripts/orca-autoupdate.sh
```

```ini
# ~/.config/systemd/user/orca-autoupdate.timer
[Unit]
Description=Daily Orca server auto-update check

[Timer]
OnCalendar=*-*-* 04:30:00
RandomizedDelaySec=20m
Persistent=true

[Install]
WantedBy=timers.target
```

```bash
chmod +x scripts/orca-autoupdate.sh
systemctl --user daemon-reload
systemctl --user enable --now orca-autoupdate.timer
systemctl --user list-timers orca-autoupdate.timer
```

- 04:30 是空闲时段（避开 22:00 夜班）；`RandomizedDelaySec` 打散整点；`Persistent=true` 在关机错过后补跑
- 需要 `Linger=yes`（`loginctl enable-linger <user>`）才能让 user timer 在无人登录时运行
- 想看它最近做了什么：`tail -n 20 ~/.config/orca/update.log`

## 升级前后检查

升级前：

```bash
OUT=~/orca-backups bash scripts/export-config.sh        # 配置归档（不含密钥）
AGE_RECIPIENT=age1... bash scripts/export-state.sh      # 状态快照（会短暂停/起服务）
ps -eo args= | grep claude-code                         # 确认没有 bot 在跑任务
```

升级后：

```bash
bash scripts/verify.sh
claude -p "只回答 OK"
```

`verify.sh` 检查服务、端口、settings、magpie models、bots、automations、MCP；`claude -p` 走一遍模型调用。飞书/Orca 客户端断线的话，重连后发一条消息确认。

回滚：

- **Orca**：脚本失败会自动换回旧目录；手动回滚 = 停服务 → 把 `$ORCA_DIR.bak-<旧版本>` 换回 → 启动（成功后该备份会被删除，所以需要回滚点的话用升级前状态归档）。如果新版本迁移了 `~/.config/orca` 数据导致旧版异常，用升级前的状态快照 `restore-state.sh`。
- **Claude Code**：`npm i -g @anthropic-ai/claude-code@<旧版本>`。
- **magpie**：`magpie restore <备份文件>`。

## 注意事项

- 自动更新脚本生成的 `~/orca-backups/orca-config-pre-<版本>.tar.gz` **未加密**（`chmod 600`，含凭据）；不需要可删。长期回滚点用 `export-state.sh` 的 age 加密归档。
- 升级 Orca 时短暂断连：PC 客户端（Tailscale）和手机 Relay 重开环境后自动重连；期间的飞书消息可能延迟，重连后确认。
- 新版本若迁移了数据库，只回滚旧二进制可能不够，要配合状态快照。
- Windows 的 Orca 客户端由自带 electron-updater 自动更新（`resources/app-update.yml` → `github.com/stablyai/orca`）；服务器升了大版本后客户端也别落后太多。
- 升级 Node/bun 会改变路径，可能破坏 magpie unit 里的 `OUR_FREE_MODEL_BUN` 和 `/usr/local/bin/claude` 软链；升级 Node 前先看 unit，先备份 + 测试。
