# 使用说明

## 白天：加任务

- 在对应项目的 `tasks/inbox.md` 加一行：`- [ ] 任务（优先级 P0/P1/P2，产出：…）`
- 也可以在 Orca 里直接跟小助理说，让它写进对应项目。
- 新建项目：`bash __PROJECTS_DIR__/new-project.sh <项目名> "一句话目标"`，然后往 `tasks/inbox.md` 加第一条任务；也可以直接跟小助理说。

## 新项目流程

1. 对小助理说：

   开新项目：<名字>  
   目标：<一句话>  
   第一条任务：<任务>  
   验收：<可检查标准>  
   优先级：P1

2. 小助理执行 `new-project.sh`：建目录、写 `STATUS.md`、`bots.json`，在 `PORTFOLIO.md` 加一行；检查三个项目 bot，缺失就发创建卡片，批准后套 SOUL/设模型并派给 `产品-<项目>`。
3. `产品-<项目>` 写 spec/架构/原型，拆给 `研发-<项目>`/`评审-<项目>`；研发按 TDD 实现，评审 gate。
4. 白天做，或等 22:00 夜班跑；次日看项目 `reports/YYYY-MM-DD.md` 和 `STATUS.md`。
5. 有问题/新需求继续往 `tasks/inbox.md` 加，或在 chat 里告诉小助理。

## 每项目一套 bot（L2）

- 小助理共享；每个项目有 `产品-<项目>`/`研发-<项目>`/`评审-<项目>`，映射在项目 `bots.json`。
- 新项目：`new-project.sh` 写 `bots.json`；小助理检查三个 bot，缺失会发创建卡片，老板批准后套 SOUL/设 high。
- 项目 bot 的 Home chat 就是项目工作 chat；小助理 Home 只做调度/汇报。
- 共享的同名 产品/研发/评审 只作模板，不接项目工作。
- 每周 `memory_audit.sh` 审计：项目 bot 只应有本项目，小助理/模板 bot 不应有项目事实。

## 晚上 22:00：自动执行

- 自动化「夜间项目任务」以 `小助理` 执行，流程写在 `NIGHTLY.md`。
- 没有未勾选任务时，precheck 会让整晚跳过，不唤醒 bot。
- 手动跑一次：先用 `__ORCA_IDE__ automations list` 找到「夜间项目任务」的 id，再 `__ORCA_IDE__ automations run <id>`

## 第二天：看结果

- 看项目 `reports/YYYY-MM-DD.md`；Orca 的 Home 聊天里也有一份简要汇报。
- 完成的任务已勾选；未完成的保留在原行并注明原因。

## 角色 bot

- 小助理共享；每个项目一套 产品-<项目>、研发-<项目>、评审-<项目>。
- 可选：测试-<项目>（e2e/回归）、设计-<项目>、运维-<项目>。
- 共享的同名 产品/研发/评审 只作模板，不接项目工作。
- 项目记忆统一写项目 `memory/`；bot 个人 `MEMORY.md` 只放本项目/角色偏好；每周审计。
- 小助理读项目 `bots.json` 派活；协议见 `TEAM.md`，建 bot 步骤见 `BOT-SETUP.md`。

## 飞书入口

- 飞书只对接 `小助理`（一个 app）；项目 bot 不装 connector。
- **DM-only**：私聊由小助理接单并转派；结果回当前 DM/线程，不在群里平铺。群可选，当前未配置。
- 如需群，后续把小助理拉进群；bot 之间 @ 不触发。

## 已有技能与外部工具

- `~/.claude/skills` 可放团队共享技能（可选；本仓库不附带第三方技能）。
- MCP 可选：`cnb`、`doubao-search`、`figma`，按需配置；Figma 需要一次 OAuth 授权。
- 新建的项目 bot 会自动继承这些技能和 MCP（若已配置）。

## 资源

- 同时最多跑 2 个 agent；夜间流程按项目串行处理。
- 空闲时只有 Orca（约 725 MB）和 magpie（约 278 MB）常驻，agent 用完即退。