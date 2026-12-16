# Security

## 适用场景

这是一个**专用服务器**的 bot 农场，不是桌面助手。bot 通过 Claude Code 执行 shell、读写文件、安装依赖；默认使用 full-access（`--dangerously-skip-permissions`）。这意味着：

- bot 拥有服务器用户能做的全部操作；
- 如果该用户免密 sudo，bot 等价于 root；
- 不要在日常电脑、共享主机或存放敏感数据的机器上直接跑。

## 默认安全边界

- Orca 与 magpie 只绑 `127.0.0.1`；对外只通过 Tailscale Serve（tailnet-only，当前唯一 PC 入口）、SSH 回退或 Orca Relay。
- `bootstrap.sh` 使用用户级安装，不开启免密 sudo；只有 `loginctl enable-linger` 需要一次 sudo（脚本只打印命令，不自动执行）。
- 不把 token、OAuth、age 私钥写进仓库；`.gitignore` + gitleaks CI。
- 备份状态必须 age 加密；私钥离线保存。

## 如果你要开免密 sudo

那等于把 root 交给 bot。只在隔离 VM、可随时重建、无敏感数据的环境里这么做，并明确告知使用者。

## 密钥

- `CNB_API_TOKEN`、`DOUBAO_SEARCH_API_KEY`：环境变量注入，不写仓库。
- `ANTHROPIC_AUTH_TOKEN`：`~/.claude/settings.json`，600 权限；备份时保留。
- Figma OAuth：`~/.claude/.credentials.json`；迁移时重授权更安全。
- magpie：`~/.config/magpie/web-key`、`caller-keys.json`、`logins.json`、`plugin-auth.json`。
- Orca：`~/.config/orca/*`、`~/.orca/orcad-secret-store-*.json`；与机器绑定，优先重登录。
- Feishu：connector UI；只给小助理一个应用；当前 DM-only，群可选未配置；角色 bot 不进飞书，由小助理转派。

## 网络

- 不要把 16768/3425/3426 暴露到公网；不要加 0.0.0.0 绑定。
- PC 当前使用 Tailscale Serve（tailnet-only）作为唯一入口；SSH 隧道回退需要重开隧道并新建 loopback 环境；手机使用 Relay。
- 如必须远程，先用 VPN/堡垒机。

## 第三方

Orca、magpie、Claude Code、模型供应商、CNB、火山引擎豆包搜索、Figma 和第三方技能包各有自己的许可与安全模型；本仓库不附带它们的二进制或技能内容。见 [NOTICE](NOTICE)。

## 报告问题

- 发现漏洞：使用 GitHub Security Advisory（私有）而不是公开 issue。
- 发现仓库里误提交了密钥：立即轮换密钥，再清理历史；不要只删文件。
- 不要把真实 token 贴进 issue/PR/截图。