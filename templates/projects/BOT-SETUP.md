# 建 bot 步骤

## 1. 在 Orca 桌面端创建

切到 `this host` 环境，打开 Bot/机器人列表，逐个 New bot。名称必须和 `_roles/*.md` 一致：

| 名字 | purpose（一句话） | agent | where it runs |
|---|---|---|---|
| 小助理 | 跨项目入口：杂活、派任务给项目负责人、汇总进度 | claude | this host |
| 产品 | 项目总负责人：需求、架构、原型/UI、验收、进度 | claude | this host |
| 研发 | 全栈实现：框架、后端/前端/客户端/小程序，TDD | claude | this host |
| 评审 | 质量 gate：PR、安全、覆盖、清理、文档 | claude | this host |
| 测试（可选） | e2e/回归/验收测试 | claude | this host |

共享的 产品/研发/评审 只作模板；实际项目用 `产品-<项目>`/`研发-<项目>`/`评审-<项目>`，见第 6 节。

第一个 bot 必须在 Orca UI 里手动建（没有 bot 时无法用 bot 发 offer 卡片）。建出小助理后，其余可以手动建，也可以让小助理用 `bot create --offer` 发卡片、你在 chat 里点 Create bot。

## 2. 套角色 SOUL

```bash
bash __PROJECTS_DIR__/apply-role-souls.sh
```

脚本按 bot 名字匹配 `_roles/<名字>.md`，写入各 bot 的 `SOUL.md`。

## 3. 设模型与 effort

```bash
__ORCA_IDE__ bot set --bot '小助理' --model '__MODEL_ID__' --effort high
__ORCA_IDE__ bot set --bot '产品'   --model '__MODEL_ID__' --effort high
__ORCA_IDE__ bot set --bot '研发'   --model '__MODEL_ID__' --effort high
__ORCA_IDE__ bot set --bot '评审'   --model '__MODEL_ID__' --effort high
```

## 4. 重建夜间自动化（绑定小助理）

```bash
__ORCA_IDE__ automations create \
  --name '夜间项目任务' \
  --bot '小助理' \
  --trigger '0 22 * * *' \
  --prompt '执行夜间流程：先读 __PROJECTS_DIR__/NIGHTLY.md，严格按其中步骤处理所有项目，最后按里面的格式用中文汇报。' \
  --runs-in chat \
  --results-to chat \
  --precheck 'bash __PROJECTS_DIR__/nightly-precheck.sh'
```

## 5. 验证

- `__ORCA_IDE__ bot list` 能看到共享 小助理/产品/研发/评审（可选测试另加）。
- `__ORCA_IDE__ bot tools --bot 小助理` 显示继承的 MCP（若已配置）。
- 让小助理给产品发一次 handoff，产品回复；再让产品派给研发，确认整条链路。
- 跑一次夜间自动化（手动 `automations run <id>`），看日报与 chat 汇报。

## 6. 每项目一套 bot（L2）

- `new-project.sh` 写 `bots.json`，初始只有 `产品-<项目>`。
- 小助理用 `bot list` 检查 `产品-<项目>`；缺失就 `bot create --offer` 发一张卡片，老板批准后 `apply-role-souls.sh` + `bot set ... high`，再把任务 handoff 给 `产品-<项目>`。
- `研发-<项目>`/`评审-<项目>`（默认先提）和 `测试-<项目>` 等由 `产品-<项目>` 用 `bot create --offer` 按需发卡片；老板批准后产品套 SOUL、写入 `bots.json` 并派活。卡片出现在产品的 Orca 聊天里，老板需到 Orca 点 Create bot。
- 共享的同名 产品/研发/评审 只作模板，不接项目工作。
- 飞书：DM-only。小助理 connector 已添加、私聊已验证；群可选，当前未配置。飞书只对接小助理，项目 bot 不装 connector；结果回当前 DM/线程。