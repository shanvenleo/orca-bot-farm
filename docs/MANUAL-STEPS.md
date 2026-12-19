# 手工步骤（必须由 owner 完成）

## 0. 前置

- 专用 Linux VM；非 root 用户；Node/npm、Python 3、curl、tar。
- 用户级安装后，把 `~/.local/bin` 和 `~/.local/orca-server/bin` 加进 PATH（新 shell）：
  ```bash
  export PATH="$HOME/.local/bin:$HOME/.local/orca-server/bin:$PATH"
  ```
  非登录 SSH 可能不含这两个目录。
- Orca headless 安装包、magpie 二进制、模型网关（magpie 或 Anthropic 兼容）。
- 不要把 Orca/magpie 绑公网；PC 用 Tailscale Serve（当前唯一入口）；SSH 隧道仅回退（需重开 + 新建 loopback 环境）；手机用 Relay。

## 1. 关键设置：base URL 与 token

`~/.claude/settings.json` 的 `env` 必须同时有：

```json
{
  "env": {
    "ANTHROPIC_BASE_URL": "http://127.0.0.1:3425",
    "ANTHROPIC_AUTH_TOKEN": "your-gateway-token"
  },
  "model": "your-provider/your-model"
}
```

**这两项丢了，Claude Code 会报 “Not logged in”。** 编辑 settings、恢复备份、切换模型时都要保留。bootstrap 会备份旧文件再合并；状态快照也包含 `settings.json`。

验证：

```bash
claude -p "只回复 OK" --dangerously-skip-permissions
curl -H "Authorization: Bearer $ANTHROPIC_AUTH_TOKEN" http://127.0.0.1:3425/v1/models
```

## 2. Orca 登录与配对

```bash
$ORCA_BIN auth login
```

在浏览器批准。手机需要时：

```bash
$ORCA_BIN pair --mobile --relay
```

二维码/链接约 10 分钟有效。

## 3. 第一个 bot（只能 UI）

打开 Orca 桌面端 → 切到这台机器 → 新建 bot：

- 名字：`小助理`
- agent：`claude`
- where it runs：这台机器
- purpose：跨项目入口：接杂活、派任务给项目负责人、汇总进度

**第一个 bot 必须在 UI 建**；`bot create` 从普通 shell 会被拒。建好后其余 bot 可以通过 offer 卡片创建。

## 4. 套 SOUL

```bash
PROJECTS_DIR=$HOME/projects ORCA_IDE=$ORCA_BIN bash $HOME/projects/apply-role-souls.sh
```

它会按 bot 名字匹配 `_roles/<name>.md`，渲染 `__PROJECTS_DIR__`/`__ORCA_IDE__` 后写入 `SOUL.md`。共享 bot 用通用模板；`产品-<项目>`/`研发-<项目>`/`评审-<项目>` 会注入项目身份和同项目 bot 名字。

## 5. 共享模板 bot（可选）

共享的 `产品`、`研发`、`评审` 只作模板，不接项目工作；实际项目用 `产品-<项目>`/`研发-<项目>`/`评审-<项目>`。

两种创建方式：

1. **UI 手动**：同样步骤，建 `产品`、`研发`、`评审`（可选 `测试`）。
2. **offer 卡片**：
   - 建一个临时 automation，绑定小助理，prompt 里让它逐个执行：
     ```
     /path/to/orca-ide bot create --offer --name '产品' --purpose '项目总负责人：需求、架构、原型/UI、验收、问题反馈与进度'
     /path/to/orca-ide bot create --offer --name '研发' --purpose '全栈实现：框架、后端/前端/客户端/小程序，TDD'
     /path/to/orca-ide bot create --offer --name '评审' --purpose '质量 gate：PR、安全、测试覆盖、清理、文档'
     ```
   - 手动 run 一次；owner 在 chat 里逐个点 **Create bot**；
   - 删掉临时 automation。
   - 每个名字只点一次；重复卡片忽略。

## 6. 夜间自动化

```bash
ORCA_BIN=$ORCA_BIN BOT_NAME=小助理 PROJECTS_DIR=$HOME/projects \
  bash scripts/create-nightly-automation.sh
```

它创建 `夜间项目任务`：22:00 Asia/Shanghai，绑定小助理，precheck 为 `nightly-precheck.sh`。没有未勾选任务时整晚跳过。

## 7. 可选：Figma / 飞书 / 技能

- **Figma**：`claude mcp login figma --no-browser`，在浏览器授权；回调端口默认 8765。
- **飞书**：DM-only。`小助理` 的 connector 已添加、私聊已验证；群不做（可选，当前未配置）。飞书只对接小助理，项目 bot 不装 connector；结果回当前 DM/线程。
- **第三方技能**：本仓库不打包 mattpocock/Figma 技能；从上游安装或复制你自己的技能到 `~/.claude/skills/<name>/`。TDD 规则在项目 `CLAUDE.md` 和角色 SOUL 里，不依赖技能是否被调用。

## 8. 新项目

```bash
bash $HOME/projects/new-project.sh <项目名> "一句话目标"
```

它会复制模板、写 `STATUS.md`、写 `bots.json`（初始只有 `产品`）、在 `PORTFOLIO.md` 加一行。`bots.json` 形如：

```json
{"产品": "产品-<项目>"}
```

然后：

1. 对小助理说“开新项目 …”；它检查 `产品-<项目>`，缺失就用 `bot create --offer` 发**一张**卡片。
2. owner 在 chat 里点 **Create bot**。
3. 运行 `apply-role-souls.sh`，给 `产品-<项目>` 注入项目身份；`bot set` 设为 high。
4. 把第一条任务派给 `产品-<项目>`。
5. `产品-<项目>` 按需用 `bot create --offer` 发 `研发-<项目>`/`评审-<项目>`/`测试-<项目>` 卡片（默认先提研发 + 评审）；批准后产品套 SOUL、写入 `bots.json`。

然后往 `tasks/inbox.md` 加第一条任务：

```text
- [ ] 任务（优先级 P1，产出：…）
```

也可以直接对小助理说：项目名、任务、验收、优先级。

### 项目 bot（L2）与记忆审计

- 每个项目初始只有 `产品-<项目>`，`研发-<项目>`/`评审-<项目>`/`测试-<项目>` 由产品按需发卡片创建；映射在项目 `bots.json`；共享的同名 bot 只作模板。
- 项目 bot 由 `apply-role-souls.sh` 注入项目身份；项目 bot 的 Home chat 就是项目工作 chat。
- 查看映射：
  ```bash
  cat $HOME/projects/<项目>/bots.json
  ```
- 每周审计个人记忆：
  ```bash
  bash $HOME/projects/memory_audit.sh
  ```
  项目 bot 只应有本项目；发现跨项目事实就迁回项目 `memory/`，并让对应 bot 用 `bot memory forget` 清理个人 `MEMORY.md`。
- 创建每周审计自动化：
  ```bash
  ORCA_BIN=... PROJECTS_DIR=$HOME/projects bash scripts/create-memory-audit-automation.sh
  ```
  默认每周日 21:00，小助理执行。

## 9. 切换模型

1. 改 `~/.claude/settings.json` 的 `model` 和 `ANTHROPIC_DEFAULT_*`；保留 base/token。
2. 每个 bot：
   ```bash
   $ORCA_BIN bot set --bot '小助理' --model '<model-id>' --effort high
   ```
   对所有共享和项目 bot 都做一遍。`bot set` 对已打开 chat 下一轮生效。
3. 确认 magpie 的 `/v1/models` 里有该模型。
4. `scripts/verify.sh`。

## 10. 验收

- `scripts/verify.sh`
- 小助理 → `产品-<项目>` → `研发-<项目>` → 回传
- `研发-<项目>` → `评审-<项目>` → 回传
- 手动跑一次夜间自动化，看日报与 chat 汇报