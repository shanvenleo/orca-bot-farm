# orca-bot-farm

在 Linux 服务器上搭一套**多项目 bot 农场**的 Claude Code skill + bootstrap kit。

- **Orca**：bot 运行时（每个 bot 有 Home chat、SOUL、记忆、技能、MCP）
- **Claude Code**：每个 bot 的实际 agent
- **magpie**：模型网关
- **每个项目**：一个目录，带共享记忆、任务收件箱和日报

> 状态：**v0.1.3**（最新标签）。`v0.1` 于 2026-12-16 在干净的 Ubuntu 24.04 CVM（2C4G 竞价实例）上验证通过：服务、settings、模型调用、项目模板、`verify.sh`。之后 `v0.1.1` 补中文文档、`v0.1.2` 搜索切到豆包、`v0.1.3` 产品按需建 bot 流程。仍需手工：Orca 登录/首个 bot、MCP token、Figma/飞书。详见 [docs/CLEAN-VM-TEST.md](docs/CLEAN-VM-TEST.md)。

[English](README.en.md)

## 它解决什么问题

- 手机或 PC 给远端 bot 发任务，bot 在服务器上跑 Claude Code，经 magpie 调模型。
- 每个项目先有一个 `产品-<项目>` 负责人，再按需配 `研发 / 评审 / 测试` 等项目 bot；项目记忆和 chat 不互相串。
- 小助理只做立项、调度和汇总；项目细节直接找对应的 `产品-<项目>`，下游 bot 由产品按需发创建卡片（你点 Create bot 批准）。
- 白天提需求，22:00 夜班自动执行，第二天看日报和 `STATUS.md`。
- 小助理作为统一入口：接杂活、派任务给项目负责人、汇总进度；飞书只走 DM。
- 配置可备份、可迁移、可更新：声明式配置进 Git，状态用 age 加密快照。

## 架构

```text
飞书 DM / PC Orca（Tailscale）/ 手机 Relay
                    │
                 小助理
                    │ 读项目 bots.json
         产品-<项目>（项目总负责人）
          │ 按需发创建卡片（你点 Create bot）
              ├── 研发-<项目>（TDD 实现）
              ├── 评审-<项目>（PR/安全/覆盖）
              └── 测试-<项目>（可选）
                    │
     项目 memory/ + tasks/inbox.md + reports/
```

- 小助理共享；`产品/研发/评审` 共享同名 bot 只作模板。
- 每个项目初始只有 `产品-<项目>`；`研发-<项目>` / `评审-<项目>` / `测试-<项目>` 由产品按需发创建卡片（`bot create --offer`，你点 Create bot 才生效）。
- 产品 bot 不跑长任务：只做规划、派活、验收与回复；长活 handoff 给研发/测试。
- 项目 bot 由 `apply-role-souls.sh` 注入项目身份和同项目 bot 名字。
- 夜间任务：22:00，小助理读项目 `bots.json` 派活；夜间不建 bot，没任务时 precheck 跳过。

## 团队编制（L2）

| Bot | 职责 | 不做什么 |
|---|---|---|
| 小助理（共享） | 入口、杂活、调度、飞书 DM、`PORTFOLIO.md` | 产品决策、写功能代码 |
| 产品-<项目> | **项目总负责人**：需求、架构、原型/UI、验收、问题反馈、进度；按需创建下游 bot | 写功能代码、跑长任务 |
| 研发-<项目> | 全栈实现、框架、TDD、PR | 合并、发布、擅自扩范围 |
| 评审-<项目> | PR、安全、测试覆盖、清理、文档 gate | 改功能 |
| 测试-<项目>（可选） | e2e、回归、验收 | 写产品代码 |

完整职责和边界见 [docs/BOT-ROLES.md](docs/BOT-ROLES.md) 和 [templates/projects/TEAM.md](templates/projects/TEAM.md)。

## 它能提供

- Orca 用户级 systemd 服务，只绑 `127.0.0.1`
- magpie 网关，只绑 loopback
- PC 入口：Tailscale Serve（tailnet-only）；SSH 隧道作回退；手机用 Orca Relay
- 项目模板：`_template`、`TEAM.md`、`NIGHTLY.md`、`memory/`、`tasks/inbox.md`、`reports/`
- `new-project.sh`：建项目、写 `STATUS.md`、`bots.json`（初始只有 `产品`）、`PORTFOLIO.md`
- 通用 `apply-role-souls.sh`：支持 `<role>-<project>`，新增角色只需加 `_roles/<role>.md`
- 产品 bot 按需建团队：用 `bot create --offer` 发 `研发`/`评审`/`测试` 等创建卡片，你点 Create bot 才生效
- 夜间自动化 + 每周记忆审计
- 飞书 DM-only：只给小助理一个 connector；项目 bot 不进飞书
- 豆包搜索 MCP（`doubao-search`）+ 全角色搜索规则（内置 WebSearch 经第三方网关不可用）
- 可选 MCP：CNB、豆包搜索（火山引擎）、Figma
- 配置归档 + age 加密状态快照 + 恢复/校验脚本
- 升级与自动更新：Claude Code / magpie 用内置自动更新；Orca 用 `scripts/orca-autoupdate.sh` + systemd user timer；国内 GitHub 镜像与校验见 [docs/UPGRADE.md](docs/UPGRADE.md)

## 它不做什么

- 不打包 Orca/magpie 二进制；使用者自行获取并遵守许可。
- 不自动创建 bot：第一个 bot 只能在 Orca UI 创建，之后所有 `bot create --offer` 都要你点 Create bot。
- 不代替你登录 Orca、配对手机、授权 Figma、添加飞书 connector。
- 不提供模型供应商凭证。

这里的“一键”指：**一条 bootstrap 命令 + 几个确认**，不是完全无人值守。

## 前置条件

- Linux（Ubuntu/Debian 测试过）
- 非 root 用户，正常 home；`sudo` 只用于 `loginctl enable-linger`
- Python 3、`curl`、`tar`、`openssl`
- Node.js + npm（用于 Claude Code）
- Orca headless tarball、magpie 二进制
- 一个 Anthropic 兼容模型网关（magpie 或其它）
- 可选：CNB token、豆包搜索 key、Figma 账号、飞书应用

## 快速开始

### 方式 A：作为 Claude Code skill

```powershell
git clone https://github.com/shanvenleo/orca-bot-farm.git "$env:USERPROFILE\.claude\skills\orca-bot-farm"
```

在 Claude Code 里说：

> 用 orca-bot-farm 在这台服务器上搭一套多 bot 项目团队

skill 会检查主机、询问 `MODEL_ID` / Orca tarball / magpie 二进制 / 可选 token，然后运行 `scripts/bootstrap.sh`。

### 方式 B：手动 bootstrap

```bash
MODEL_ID=your-provider/your-model \
ORCA_TARBALL=/path/to/orca-server-linux-x64.tar.gz \
MAGPIE_BIN=/path/to/magpie \
ANTHROPIC_BASE_URL=http://127.0.0.1:3425 \
ANTHROPIC_AUTH_TOKEN=... \
bash scripts/bootstrap.sh
```

装完后按输出里的手工步骤走；详细版见 [docs/MANUAL-STEPS.md](docs/MANUAL-STEPS.md)。

## 手工确认项

1. Orca 登录 / 手机 Relay 配对
2. 在 Orca 桌面端创建第一个 bot：`小助理`
3. 套 SOUL、建共享模板 bot（可选）
4. 每个项目：小助理发 `产品-<项目>` 一张 offer 卡片，你点 Create bot；下游 `研发/评审/测试` 由产品按需发卡片
5. 创建夜间自动化和每周记忆审计
6. 豆包搜索 key（可选）、Figma OAuth（可选）、飞书 DM（可选）

## 自动化 vs 手工

| 步骤 | 自动 | 手工 |
|---|---|---|
| 安装 Claude Code / 服务 / 模板 | ✅ | |
| settings 合并（保留 base URL/token） | ✅ | |
| 项目模板、角色 SOUL | ✅ | |
| MCP（CNB/豆包搜索） | ✅（有 token/key） | |
| 夜间自动化 | ✅（bot 已存在） | |
| verify/doctor/backup | ✅ | |
| Orca 登录 / 手机 Relay | | ✅ |
| 第一个 bot（小助理） | | ✅ 只能 UI |
| 共享模板 bot | offer 卡片 | ✅ 点 Create bot |
| `产品-<项目>` | offer 卡片（小助理发） | ✅ 点 Create bot |
| 下游 `研发/评审/测试` | offer 卡片（产品按需发） | ✅ 点 Create bot |
| Figma OAuth / 飞书 connector | | ✅ |
| 模型供应商 key | | ✅ |

## 目录结构

```text
SKILL.md                     Claude Code skill 入口
README.md                    中文说明（本文件）
README.en.md                 English
LICENSE / NOTICE / SECURITY.md
scripts/                     bootstrap、doctor、verify、MCP、备份、恢复、升级、自动化
templates/projects/          项目模板、角色、TEAM、NIGHTLY、OPERATIONS
templates/systemd/           用户级 systemd unit 模板
config/                      settings/MCP/版本示例
docs/                        架构、手册、备份、排障、角色、FAQ、测试记录
.github/workflows/           shellcheck + gitleaks
```

## 文档

- [docs/INDEX.md](docs/INDEX.md)：文档索引（先读这个）
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)：架构与 L2 隔离
- [docs/MANUAL-STEPS.md](docs/MANUAL-STEPS.md)：逐步安装/登录/建 bot
- [docs/BOT-ROLES.md](docs/BOT-ROLES.md)：角色职责与边界
- [docs/BACKUP.md](docs/BACKUP.md)：配置/状态备份、迁移
- [docs/UPGRADE.md](docs/UPGRADE.md)：升级、自动更新、国内 GitHub 镜像、回滚
- [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)：常见故障
- [docs/FAQ.md](docs/FAQ.md)：常见问题
- [docs/CLEAN-VM-TEST.md](docs/CLEAN-VM-TEST.md)：干净 VM 测试记录

## 网络入口

- PC：Tailscale Serve（tailnet-only，当前唯一入口）；SSH 隧道已停，仅作回退（重开 + 新建 loopback 环境）
- 手机：Orca Relay
- Orca/magpie 始终只绑 `127.0.0.1`，不暴露公网

## 飞书

- **DM-only**；只给小助理一个 connector；项目 bot 不装 Feishu
- 小助理 DM 接单 → Orca orchestration → `产品-<项目>` → 结果回当前 DM/线程
- 群可选，当前未配置

## 搜索

- MCP：`doubao-search`（user scope，所有 bot 共享），工具 `mcp__doubao-search__web_search`
- 实现：`config/mcp/doubao-search-mcp.py`，调火山引擎豆包搜索 HTTP API；key 走 `DOUBAO_SEARCH_API_KEY`
- 各角色 SOUL 已写明：需要外部信息时先搜索并引用来源；内置 WebSearch 经第三方网关不可用，不要调用
- 安装：`CNB_API_TOKEN=... DOUBAO_SEARCH_API_KEY=... bash scripts/install-mcp.sh`

## 备份

- 配置：`scripts/export-config.sh`（不含真实 token，可进私有 Git）
- 状态：`AGE_RECIPIENT=... scripts/export-state.sh`（age 加密，含凭据）
- 恢复：`AGE_IDENTITY=... scripts/restore-state.sh <archive>`
- 关键：`~/.claude/settings.json` 里的 `ANTHROPIC_BASE_URL`、`ANTHROPIC_AUTH_TOKEN` 必须保留

详见 [docs/BACKUP.md](docs/BACKUP.md)。

## 版本

| Tag | 内容 |
|---|---|
| `v0.1` | 首版；干净 Ubuntu 24.04 CVM 上 bootstrap 验证通过 |
| `v0.1.1` | 中文 README 与 docs；英文镜像 `README.en.md` |
| `v0.1.2` | 搜索从 Tavily 切换为火山引擎豆包搜索；全角色补搜索规则 |
| `v0.1.3` | 小助理只发 `产品-<项目>` 卡片；产品按需发下游 bot 卡片；产品不跑长任务 |

## 安全

这套 bot 运行 Claude Code 全工具权限。请用**专用 VM**，不要把 Orca/magpie 绑公网，不要在日常电脑上跑。详见 [SECURITY.md](SECURITY.md)。

## License

本仓库自己的脚本/模板用 MIT；Orca、magpie、Claude Code、模型供应商和第三方技能包各有自己的许可，见 [NOTICE](NOTICE)。
