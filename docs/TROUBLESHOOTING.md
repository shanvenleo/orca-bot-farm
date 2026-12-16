# 故障排查

| 现象 | 检查 / 处理 |
|---|---|
| Claude 报 `Not logged in` | `~/.claude/settings.json` 是否还有 `ANTHROPIC_BASE_URL`、`ANTHROPIC_AUTH_TOKEN`；从备份合并，不要只改 model |
| `claude -p` 报 `unrecognized_model` | 自定义模型 ID 的警告；只要 magpie 返回正常，可忽略 |
| Orca bot 列表为空 | 账号/云同步可能清掉；重新登录，第一个 bot 用 UI 重建 |
| `bot create` 被拒 | 普通 shell 不允许；第一个 bot 用 UI，后续在 bot chat 里用 `--offer` |
| `no_active_sender_terminal` | `orchestration send` 必须在 bot/Orca terminal 里执行，不能纯 SSH |
| MCP 某个服务失败 | `claude mcp list`；CNB/豆包搜索检查 token/key；Figma 重新 `claude mcp login figma --no-browser` |
| Figma 显示 Connected 但 tools 超时 | 远程 MCP 慢/授权过期；重授权，或稍后重试 |
| 飞书群 @ 没反应（群可选未配置） | 当前 DM-only；若启用群，确认小助理在群里、@ 到它、connector 在线；`~/.config/orca/lark-state.json` 的 `threads` 是否为 0 |
| 飞书回复不在群里平铺 | 当前 DM-only；若启用群，Orca 把回复写在飞书线程里，点开线程看 |
| 夜间任务没跑 | precheck 没找到 `- [ ]`；检查 projects 的 `tasks/inbox.md` |
| PC Orca 连不上 | PC 是否运行 Tailscale 并登录同一账号；当前唯一入口是 `ws://<tailscale-ip>:16768`。SSH 回退需重开隧道并新建 loopback 环境；手机可用 Relay |
| 夜间任务跑了但没派活 | 项目 bot 不存在或 `bots.json` 名字不匹配；`bot list` + `cat <项目>/bots.json` |
| 派活落在 Home/找不到项目 bot | 项目 `bots.json` 缺映射或名字不对；`cat <项目>/bots.json`，按名字发 offer 卡片重建项目 bot |
| 项目 bot 没有项目身份 | 没跑 `apply-role-souls.sh` 或项目目录不存在；跑脚本，SOUL 首行应是 `# 产品-<项目>` 且带项目路径 |
| 项目 bot 记忆混入其他项目 | 跑 `memory_audit.sh`，把内容迁回项目 `memory/`，再让对应 bot 用 `bot memory forget` 清理个人 `MEMORY.md` |
| 共享/模板 bot 记忆出现项目事实 | 同样迁回项目 memory；共享 bot 只作模板，不应带项目事实 |
| 每周审计没跑 | `create-memory-audit-automation.sh` 是否执行；`automations list` 看「每周记忆审计」 |
| 服务起不来 | `systemctl --user status orca-serve magpie-gateway`；`journalctl --user -u ...` |
| 端口没监听 | unit 的 `ExecStart` 路径/端口；`ss -tlnp` |
| 内存吃紧 | ≤2 个并发 agent；MCP 每个活跃会话会多起进程 |
| 恢复后 bot 不在 | Orca 凭据/ID 机器绑定；重新登录 + UI 首 bot + SOUL + automation |
| 权限问题 | 不要默认免密 sudo；Orca/magpie 用户级安装；linger 用一次 sudo |

## 常用命令

```bash
bash scripts/doctor.sh
bash scripts/verify.sh
systemctl --user status orca-serve.service magpie-gateway.service
journalctl --user -u orca-serve.service -n 100 --no-pager
tail -50 ~/.config/magpie/magpie-gateway.log
$ORCA_BIN bot list
$ORCA_BIN automations list
claude mcp list
```

## 恢复顺序

1. 服务/端口
2. Claude settings（base/token）
3. magpie models
4. Orca 登录
5. 第一个 bot → SOUL → 其他 bot
6. 夜间自动化
7. 派活 smoke test