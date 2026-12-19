# 文档索引

先读 [README](../README.md)，再按需要往下看。

| 文档 | 内容 | 什么时候读 |
|---|---|---|
| [README](../README.md) | 项目是什么、快速开始、能力边界 | 第一次接触 |
| [ARCHITECTURE](ARCHITECTURE.md) | 组件、L2 拓扑、项目 chat/记忆隔离、夜班 | 想理解原理 |
| [MANUAL-STEPS](MANUAL-STEPS.md) | 逐步安装、Orca 登录、首个 bot、项目 bot、Figma/飞书 | 真正开始搭 |
| [BOT-ROLES](BOT-ROLES.md) | 小助理/产品/研发/评审的职责、边界、产出 | 想调整团队编制 |
| [BACKUP](BACKUP.md) | 配置归档、age 加密状态、迁移、恢复 | 上线前/迁移 |
| [UPGRADE](UPGRADE.md) | 升级、自动更新、国内 GitHub 镜像、回滚 | 上线后/更新组件 |
| [TROUBLESHOOTING](TROUBLESHOOTING.md) | 常见故障与排查命令 | 出问题时 |
| [FAQ](FAQ.md) | 为什么这样设计、常见疑问 | 选型/评审 |
| [CLEAN-VM-TEST](CLEAN-VM-TEST.md) | 干净 Ubuntu 24.04 上的 bootstrap 验证记录 | 想知道验证到什么程度 |
| [SECURITY](../SECURITY.md) | full-access、sudo、loopback、密钥 | 部署前必读 |
| [TEAM](../templates/projects/TEAM.md) | 项目内协作协议、handoff、gate | 建项目后 |
| [BOT-SETUP](../templates/projects/BOT-SETUP.md) | 建 bot、套 SOUL、设模型、建自动化 | 建 bot 时 |
| [SKILL](../SKILL.md) | Claude Code 执行手册（英文） | 让 agent 自己搭 |

## 推荐顺序

1. README → 2. ARCHITECTURE → 3. SECURITY → 4. MANUAL-STEPS → 5. BOT-ROLES → 6. BACKUP → 7. UPGRADE → 8. TROUBLESHOOTING/FAQ

## 一句话

- 想搭：看 MANUAL-STEPS
- 想改团队：看 BOT-ROLES + TEAM
- 想迁移：看 BACKUP
- 想升级/开自动更新：看 UPGRADE
- 出问题：看 TROUBLESHOOTING + FAQ
- 想知道验证程度：看 CLEAN-VM-TEST