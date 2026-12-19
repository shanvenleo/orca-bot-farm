# 架构

## 组件

```text
phone (Orca Relay)  ─┐
PC (Tailscale Serve; SSH fallback) ─┼─→  Orca server  127.0.0.1:16768
                      │      │
                      │      ├─ bots (小助理 / 产品 / 研发 / 评审)
                      │      │     └─ Claude Code
                      │      │           └─ magpie gateway 127.0.0.1:3425
                      │      │                 └─ model provider
                      │      ├─ MCP: cnb / doubao-search / figma
                      │      └─ automations (22:00 nightly)
                      │
                      └─ projects/  (shared memory, tasks, reports)
```

| 组件 | 作用 |
|---|---|
| Orca server（headless） | bot 运行时；每个 bot 有 Home chat、SOUL、MEMORY、skills、MCP |
| Claude Code | 每个 bot 的实际 agent，带工具、TDD、文件访问 |
| magpie | 模型网关；向 Claude Code 暴露 Anthropic 兼容接口 |
| Orca Relay / Tailscale Serve / SSH fallback | 手机/PC 到 loopback 的入口；Tailscale 只开 tailnet，不暴露公网；SSH 需重开 + 新建 loopback 环境 |
| projects/ | 项目工作区；`memory/` 共享记忆，`tasks/inbox.md` 任务 |
| automations | 定时任务；夜间流程以 `小助理` 执行 |

## 机器人角色

| Bot | 作用 | 不做什么 |
|---|---|---|
| 小助理（共享） | 入口、杂活、调度、`PORTFOLIO.md` | 产品决策、写代码 |
| 产品-<项目> | 项目总负责人；需求、架构设计、原型/UI、验收、进度、`STATUS.md` | 写功能代码 |
| 研发-<项目> | 全栈实现、框架、TDD、PR | 合并、发布、扩范围 |
| 评审-<项目> | PR、安全、覆盖率、清理、文档 gate | 改功能 |
| 测试-<项目>（可选） | e2e/回归/验收 | 写产品代码 |

共享的 `产品`/`研发`/`评审` 只作模板，不接项目工作。

## 项目记忆

- 每个项目一个目录，根目录 `CLAUDE.md` 说明规则；`memory/` 放事实、决策、术语。
- 同项目的 project bot 读写同一个 `memory/`；项目 bot 个人 `MEMORY.md` 只放本项目/角色偏好。
- `bots.json` 记录项目内已创建的 bot 名字映射（初始只有 `产品`；`研发`/`评审`/`测试` 由产品按需创建后补充）。

## 飞书入口

- 飞书只对接 `小助理`（一个 app）；项目 bot 不装 Feishu connector。
- **DM-only**：私聊由小助理接单，用 orchestration 转派给 `产品-<项目>`；结果回到当前 DM/线程。群可选，当前未配置。
- 如需群，后续把小助理拉进群；bot 之间互相 @ 不会触发。

## 记忆隔离（L2）

- 小助理共享；每个项目初始有 `产品-<项目>`；`研发`/`评审`/`测试` 等由产品按需发创建卡片；映射在项目 `bots.json`。
- 项目 bot 的 Home chat 就是项目工作 chat；Home 只做调度/汇报。
- 项目 bot 由 `apply-role-souls.sh` 注入项目身份；项目事实写项目 `memory/`；个人 `MEMORY.md` 只放本项目/角色偏好。
- 每周 `memory_audit.sh`：项目 bot 只应有本项目，小助理/模板 bot 不应有项目事实。
- L2 隔离 bot 记忆和 chat；文件系统仍共享，L3 才隔离文件。

## 任务生命周期

1. 老板 → 小助理：想法/任务/新项目。
2. 小助理 → `产品-<项目>`（项目负责人）：handoff，带项目路径/验收/期限。
3. `产品-<项目>` 按需发 `研发-<项目>`/`评审-<项目>`/`测试-<项目>` 创建卡片（老板批准后写入 `bots.json`），再 → `研发-<项目>`：spec + 架构 + 验收 + 任务；研发 TDD。
4. `研发-<项目>` → `评审-<项目>`：分支/PR + 测试结果。
5. `评审-<项目>` → `研发-<项目>`（退回）或 `产品-<项目>`（通过）。
6. `产品-<项目>` 更新 `STATUS.md`；小助理更新 `PORTFOLIO.md` 并汇报。

## 夜间

- 22:00 触发，绑定小助理；precheck 没有 `- [ ]` 任务就跳过。
- 有小助理→`产品-<项目>`→`研发-<项目>`/`评审-<项目>` 的派活链路；夜间不建 bot，产品或角色 bot 未建好时小助理兜底自己执行，缺的角色记进日报。
- 次日看 `reports/YYYY-MM-DD.md`、`STATUS.md`、chat 汇报。

## 资源

- 空闲：Orca ~725 MB + magpie ~278 MB。
- 活跃 agent 每个约 160 MB，另加 MCP 客户端；3.6 GiB 机器建议同时 ≤2 个 agent。
- 夜间按项目串行。

## 边界

- Orca/magpie 只绑 `127.0.0.1`。
- 手机用 Orca Relay；PC 当前**唯一入口是 Tailscale Serve**（tailnet-only，例如 `ws://<tailscale-ip>:16768`）。SSH 隧道已停，仅作回退：需要重开隧道并新建一个 loopback 环境。Orca/magpie 本身仍只绑 127.0.0.1。
- bot 全工具权限；只应跑在专用 VM。