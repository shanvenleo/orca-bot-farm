# 项目：{{NAME}}

这是本项目的 bot 共享工作区与记忆区。小助理、产品、研发、评审等 bot 都在这里协作。

## 进入项目先做

1. 读本文件。
2. 读 `memory/README.md`、`memory/facts.md`、`memory/decisions.md`、`memory/glossary.md`。
3. 读 `STATUS.md`，看 `tasks/inbox.md` 里与你角色相关的未完成任务。
4. 协作协议见 `__PROJECTS_DIR__/TEAM.md`。
5. 读 `bots.json`：已创建的同项目 bot 名字映射（`产品` 必有；`研发`/`评审`/`测试` 等由产品按需创建后补充）。

## 记忆规则（重要）

- 项目事实写在 `memory/facts.md`，一行一条，格式：`- YYYY-MM-DD · 事实 · 来源`，最新在上。
- 决策写 `memory/decisions.md`，格式：`## YYYY-MM-DD 决策标题` + 一句背景 + 结论。
- 术语写 `memory/glossary.md`。
- 每个 bot 的个人 `MEMORY.md` 只放跨项目的全局偏好；项目内容一律写本项目 `memory/`，避免串项目。
- 只读写本项目目录。不要读其他项目目录，不要把本项目内容写进别的项目。
- 不写密钥、token、密码。

## 任务

- `tasks/inbox.md`：白天往里加 `- [ ] 任务描述（优先级 P0/P1/P2，产出：…）`。
- 完成后改成 `- [x] YYYY-MM-DD`；失败保留并注明原因。
- 每日报告写 `reports/YYYY-MM-DD.md`。

## 开发规则（代码类任务）

- **先测试后实现**：先写一个失败的测试，再做最小实现让测试通过，循环推进（TDD）。
- 修 bug 先写复现测试；跑不起来的测试不算通过。
- 如果装了 `tdd`、`diagnosing-bugs`、`code-review`、`codebase-design` 等技能，写代码/修 bug 时优先按 `tdd` 技能流程执行；没有技能也按上面的 TDD 规则做。
- 完成后把关键决策写进 `memory/decisions.md`，把可复用事实写进 `memory/facts.md`。

## 角色分工（bot 团队）

- **小助理**：跨项目入口、杂活、调度；派任务给本项目负责人（产品）。
- **产品**：本项目总负责人；需求、架构设计、验收标准、优先级、原型/UI、问题反馈、进度；按需向老板提案创建 研发/评审/测试 等 bot；产出 `docs/specs/`、`docs/architecture/`、`STATUS.md`。
- **研发**：全栈实现（后端/前端/客户端/小程序）、框架搭建、TDD；产出代码与实现说明。
- **评审**：PR 评审、安全检查、测试覆盖、工作区清理、文档维护；通过后才能合并。
- **（可选）测试**：e2e、回归、验收；单元测试仍由研发按 TDD 负责。

角色 bot 只做自己角色内的部分；拿不准的写进 `tasks/inbox.md` 并标注「需要人决策」，不要替老板拍板。协作协议、handoff 格式见 `__PROJECTS_DIR__/TEAM.md`。

## 夜间流程

见 `__PROJECTS_DIR__/NIGHTLY.md`。