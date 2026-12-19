# orca-bot-farm

[中文](README.md) | English

A **Claude Code skill + bootstrap kit** for a multi-project bot farm on a Linux server.

- **Orca**: bot runtime (each bot has a Home chat, SOUL, memory, skills, MCP)
- **Claude Code**: the agent each bot runs
- **magpie**: model gateway
- **Each project**: a folder with shared memory, a task inbox and daily reports

> Status: **v0.1.3** (latest tag). `v0.1` was validated on 2026-12-16 on a clean Ubuntu 24.04 CVM (2C4G spot): services, settings, model call, project template, `verify.sh`. Since then `v0.1.1` added Chinese docs, `v0.1.2` switched search to Doubao, `v0.1.3` let the product bot propose project bots. Still manual: Orca login/first bot, MCP tokens, Figma/Feishu. See [docs/CLEAN-VM-TEST.md](docs/CLEAN-VM-TEST.md).

## What it solves

- Send tasks to remote bots from your phone or PC; bots run Claude Code on the server and call models through magpie.
- Each project starts with one `产品-<项目>` (product) lead, then adds `研发 / 评审 / 测试` (dev / review / test) bots as needed; project memory and chats stay separate across projects.
- 小助理 only does intake, dispatch and roll-up; product details go straight to the matching `产品-<项目>`; downstream bots are proposed by the product bot (you click Create bot to approve).
- File requirements by day, let the 22:00 night shift run, review reports and `STATUS.md` the next morning.
- 小助理 is the single entry point: chores, task dispatch to project leads, progress roll-up; Feishu is DM-only.
- Backup, migration and updates: declarative config goes into Git, state into age-encrypted snapshots.

## Architecture

```text
Feishu DM / PC Orca (Tailscale) / phone Relay
                    │
                 小助理
                    │ reads project bots.json
         产品-<项目> (project lead)
          │ proposes bot cards (you click Create bot)
              ├── 研发-<项目> (TDD implementation)
              ├── 评审-<项目> (PR / security / coverage)
              └── 测试-<项目> (optional)
                    │
     project memory/ + tasks/inbox.md + reports/
```

- 小助理 is shared; the shared `产品` / `研发` / `评审` bots are templates only.
- A new project starts with `产品-<项目>` only; `研发-<项目>` / `评审-<项目>` / `测试-<项目>` are proposed by the product bot (`bot create --offer`; nothing exists until you click Create bot).
- The product bot does not run long tasks: it plans, dispatches, accepts and replies; long work is handed off to dev/test.
- `apply-role-souls.sh` injects project identity and same-project bot names into project bot SOULs.
- Nightly run at 22:00: 小助理 reads project `bots.json` and dispatches; no bots are created at night; empty nights are skipped by precheck.

## Team roster (L2)

| Bot | Responsibility | Not responsible for |
|---|---|---|
| 小助理 (shared) | Entry point, chores, dispatch, Feishu DM, `PORTFOLIO.md` | Product decisions, writing code |
| 产品-<项目> | **Project lead**: requirements, architecture, prototype/UI, acceptance, feedback, progress; proposes downstream bots as needed | Writing code, running long tasks |
| 研发-<项目> | Full-stack implementation, scaffolding, TDD, PRs | Merging, releases, scope creep |
| 评审-<项目> | PR, security, test coverage, cleanup, docs gate | Changing features |
| 测试-<项目> (optional) | e2e, regression, acceptance | Writing product code |

Full duties and boundaries: [docs/BOT-ROLES.md](docs/BOT-ROLES.md) and [templates/projects/TEAM.md](templates/projects/TEAM.md).

## What you get

- Orca server as a systemd **user** service, loopback only (`127.0.0.1`)
- magpie gateway on loopback
- PC access via **Tailscale Serve** (tailnet-only, the current only PC entry); SSH tunnel is a fallback that needs reopening + a new loopback environment; phone via Orca Relay
- Project layout: `_template`, `TEAM.md`, `NIGHTLY.md`, per-project `memory/`, `tasks/inbox.md`, `reports/`
- `new-project.sh`: creates the project, writes `STATUS.md`, `bots.json` (with `产品` only) and a `PORTFOLIO.md` row
- Generic `apply-role-souls.sh`: supports `<role>-<project>`; a new role only needs `_roles/<role>.md`
- Product bot builds the team on demand: `bot create --offer` cards for `研发`/`评审`/`测试`; effective only after you click Create bot
- Nightly automation plus a weekly memory audit
- Feishu **DM-only**: only 小助理 gets a connector; project bots stay out of Feishu
- Doubao Search MCP (`doubao-search`) and search rules in every role SOUL (built-in WebSearch is unusable through a third-party gateway)
- Optional MCP: CNB, Doubao Search (Volcengine), Figma
- Config export + age-encrypted state snapshots + restore/verify scripts
- Upgrade and auto-update: built in for Claude Code / magpie; `scripts/orca-autoupdate.sh` + systemd user timer for Orca; China GitHub mirror and checksum notes in [docs/UPGRADE.md](docs/UPGRADE.md)

## What it does **not** do

- It does not bundle Orca or magpie; you provide their installers/binaries and comply with their licenses.
- It does not create bots automatically: the first bot can only be created in the Orca UI, and every later `bot create --offer` needs your click on Create bot.
- It does not sign in to Orca, pair your phone, authorize Figma, or add Feishu connectors; those are owner approval gates.
- It does not provide model-provider credentials.

“One-click” here means **one bootstrap command + a few confirmations**, not unattended setup.

## Prerequisites

- Linux (Ubuntu/Debian tested)
- Non-root user with a normal home; `sudo` only for `loginctl enable-linger`
- Python 3, `curl`, `tar`, `openssl`
- Node.js + npm (for Claude Code)
- Orca headless tarball and magpie binary
- An Anthropic-compatible model gateway (magpie or any other)
- Optional: CNB token, Doubao Search key, Figma account, Feishu app

## Quick start

### Option A: as a Claude Code skill

```powershell
git clone https://github.com/shanvenleo/orca-bot-farm.git "$env:USERPROFILE\.claude\skills\orca-bot-farm"
```

In Claude Code, ask:

> 用 orca-bot-farm 在这台服务器上搭一套多 bot 项目团队

The skill checks the host, asks for `MODEL_ID`, the Orca tarball, the magpie binary and optional tokens, then runs `scripts/bootstrap.sh`.

### Option B: manual bootstrap

```bash
MODEL_ID=your-provider/your-model \
ORCA_TARBALL=/path/to/orca-server-linux-x64.tar.gz \
MAGPIE_BIN=/path/to/magpie \
ANTHROPIC_BASE_URL=http://127.0.0.1:3425 \
ANTHROPIC_AUTH_TOKEN=... \
bash scripts/bootstrap.sh
```

Then follow the manual steps printed at the end; full version in [docs/MANUAL-STEPS.md](docs/MANUAL-STEPS.md).

## Manual gates

1. Orca login / phone Relay pairing
2. Create the first bot in the Orca desktop UI: `小助理`
3. Apply SOULs; create shared template bots (optional)
4. Per project: 小助理 proposes one `产品-<项目>` card; you click Create bot; the product bot proposes `研发/评审/测试` cards as needed
5. Create the nightly automation and the weekly memory audit
6. Doubao Search key (optional), Figma OAuth (optional), Feishu DM (optional)

## Automated vs manual

| Step | Automated | Manual |
|---|---|---|
| Install Claude Code / services / templates | ✅ | |
| Settings merge (keeps base URL/token) | ✅ | |
| Project templates, role SOULs | ✅ | |
| MCP (CNB/Doubao Search) | ✅ with token + key | |
| Nightly automation | ✅ after bots exist | |
| Verify/doctor/backup | ✅ | |
| Orca login / phone Relay | | ✅ |
| First bot (`小助理`) | | ✅ UI only |
| Shared template bots | offer cards | ✅ click Create bot |
| `产品-<项目>` | offer card (from 小助理) | ✅ click Create bot |
| Downstream `研发/评审/测试` | offer cards (from product, as needed) | ✅ click Create bot |
| Figma OAuth / Feishu connector | | ✅ |
| Model provider keys | | ✅ |

## Repository layout

```text
SKILL.md                     Claude Code skill entry
README.md                    Chinese README
README.en.md                 English README (this file)
LICENSE / NOTICE / SECURITY.md
scripts/                     bootstrap, doctor, verify, MCP, backup, restore, upgrade, automation
templates/projects/          project template, roles, TEAM, NIGHTLY, OPERATIONS
templates/systemd/           user service templates
config/                      settings/MCP/versions examples
docs/                        architecture, manual, backup, troubleshooting, roles, FAQ, test record
.github/workflows/           shellcheck + gitleaks
```

## Docs

- [docs/INDEX.md](docs/INDEX.md): docs index (start here)
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): architecture and L2 isolation
- [docs/MANUAL-STEPS.md](docs/MANUAL-STEPS.md): step-by-step install/login/create bots
- [docs/BOT-ROLES.md](docs/BOT-ROLES.md): role duties and boundaries
- [docs/BACKUP.md](docs/BACKUP.md): config/state backup and migration
- [docs/UPGRADE.md](docs/UPGRADE.md): upgrades, auto-update, China GitHub mirrors, rollback
- [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md): common failures
- [docs/FAQ.md](docs/FAQ.md): frequently asked questions
- [docs/CLEAN-VM-TEST.md](docs/CLEAN-VM-TEST.md): clean-VM test record

## Network entry

- PC: Tailscale Serve (tailnet-only, the current only entry); the SSH tunnel is stopped and kept only as a fallback (reopen + new loopback environment)
- Phone: Orca Relay
- Orca/magpie always bind `127.0.0.1` only; nothing is exposed publicly

## Feishu

- **DM-only**; only 小助理 gets a connector; project bots do not install Feishu
- 小助理 takes the DM → Orca orchestration → `产品-<项目>` → result returns to the current DM/thread
- Group chat is optional and not configured

## Search

- MCP: `doubao-search` (user scope, shared by every bot); tool `mcp__doubao-search__web_search`
- Implementation: `config/mcp/doubao-search-mcp.py`, calling the Volcengine Doubao Search HTTP API; key via `DOUBAO_SEARCH_API_KEY`
- Every role SOUL says: search first when outside facts are needed and cite sources; built-in WebSearch is unusable through a third-party gateway, do not call it
- Install: `CNB_API_TOKEN=... DOUBAO_SEARCH_API_KEY=... bash scripts/install-mcp.sh`

## Backup

- Config: `scripts/export-config.sh` (no live tokens; safe for a private Git repo)
- State: `AGE_RECIPIENT=... scripts/export-state.sh` (age-encrypted, includes credentials)
- Restore: `AGE_IDENTITY=... scripts/restore-state.sh <archive>`
- Key point: keep `ANTHROPIC_BASE_URL` and `ANTHROPIC_AUTH_TOKEN` in `~/.claude/settings.json`

Details in [docs/BACKUP.md](docs/BACKUP.md).

## Versions

| Tag | Content |
|---|---|
| `v0.1` | First release; bootstrap validated on a clean Ubuntu 24.04 CVM |
| `v0.1.1` | Chinese README and docs; English mirror `README.en.md` |
| `v0.1.2` | Search switched from Tavily to Volcengine Doubao Search; search rules in every role |
| `v0.1.3` | 小助理 proposes only the `产品-<项目>` card; product proposes downstream bot cards; product does not run long tasks |

## Security

This stack runs Claude Code with full tool access. Use a **dedicated VM**, keep Orca/magpie on loopback, and treat the server user as powerful. See [SECURITY.md](SECURITY.md).

## License

MIT for this repository's own scripts and templates. Orca, magpie, Claude Code, model providers, and third-party skill packs keep their own licenses; see [NOTICE](NOTICE).
