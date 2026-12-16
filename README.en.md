# orca-bot-farm

[中文](README.md) | English

A **Claude Code skill + bootstrap kit** for a multi-bot farm on a Linux server: Orca runs the bots, Claude Code is the agent, magpie is the model gateway, and every project is a folder with shared memory and a task inbox.

> Status: **v0.1**. Bootstrap validated on a clean Ubuntu 24.04 CVM (2C4G spot) on 2026-12-16: services, settings, model call, project template, verify pass. Still manual: Orca login/first bot, MCP tokens, Figma/Feishu. See [docs/CLEAN-VM-TEST.md](docs/CLEAN-VM-TEST.md).

## What you get

- Orca server as a systemd **user** service, loopback only
- magpie gateway on loopback
- PC access via **Tailscale Serve** (tailnet-only; the current only PC entry); SSH tunnel is a fallback that needs reopening + a loopback environment; phone via Orca Relay
- Project layout: `_template`, `TEAM.md`, `NIGHTLY.md`, per-project `memory/`, `tasks/inbox.md`, `reports/`
- Shared **小助理** + template **产品/研发/评审**; per-project **产品-<项目>/研发-<项目>/评审-<项目>** (L2), mapped in `bots.json`
- `产品-<项目>` is the project total lead: requirements, architecture, prototype/UI, acceptance, feedback, progress; only excluded from writing code
- Nightly automation at 22:00, with a precheck that skips empty nights
- Per-project bot sets (L2) and a weekly memory audit
- Feishu **DM-only**: only **小助理** gets a connector; project bots stay internal; results go back to the current DM/thread (group optional, not configured)
- Optional MCP: CNB, Doubao Search (Volcengine), Figma
- Config export + age-encrypted state snapshots + restore/verify scripts

## What it does **not** do

- It does not bundle Orca or magpie; you provide their installers/binaries and comply with their licenses.
- It does not create the first bot; Orca only allows that in the desktop UI.
- It does not sign in to Orca, pair your phone, authorize Figma, or add Feishu connectors; those are owner approval gates.
- It does not provide model-provider credentials.

“One-click” here means **one bootstrap command + a few confirmations**, not unattended setup.

## Quick start

1. Clone into your Claude Code skills directory:
   ```powershell
   git clone https://github.com/<you>/orca-bot-farm.git "$env:USERPROFILE\.claude\skills\orca-bot-farm"
   ```
2. Open Claude Code and ask:
   > 用 orca-bot-farm 在这台服务器上搭一套多 bot 项目团队
3. The skill will inspect the host, ask for `MODEL_ID`, the Orca tarball, the magpie binary, and optional tokens, then run `scripts/bootstrap.sh`.
4. Complete the manual gates: Orca login, first bot, shared/project bots, Figma/Feishu.
5. Run `scripts/verify.sh` and a dispatch smoke test.

Manual bootstrap:

```bash
MODEL_ID=your-provider/your-model \
ORCA_TARBALL=/path/to/orca-server-linux-x64.tar.gz \
MAGPIE_BIN=/path/to/magpie \
ANTHROPIC_BASE_URL=http://127.0.0.1:3425 \
ANTHROPIC_AUTH_TOKEN=... \
bash scripts/bootstrap.sh
```

## Prerequisites

- Linux (Ubuntu/Debian tested)
- Non-root user with a normal home; `sudo` only for `loginctl enable-linger`
- Python 3, `curl`, `tar`
- Node.js + npm (for Claude Code)
- Orca headless tarball and magpie binary
- A model gateway reachable at `ANTHROPIC_BASE_URL` (magpie or any Anthropic-compatible gateway)
- Optional: CNB token, Doubao Search key, Figma account, Feishu app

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
| Per-project bots | offer cards | ✅ create + click Create bot |
| Figma OAuth / Feishu connector | | ✅ |
| Model provider keys | | ✅ |

## Security

This stack runs Claude Code with full tool access. Use a **dedicated VM**, keep Orca/magpie on loopback, and treat the server user as powerful. See [SECURITY.md](SECURITY.md).

## Repository layout

```text
SKILL.md                     Claude Code skill entry
README.md / README.en.md     Chinese / English
LICENSE / NOTICE / SECURITY.md
scripts/                     bootstrap, doctor, verify, MCP, backup, restore, automation
templates/projects/          project template, roles, TEAM, NIGHTLY, OPERATIONS
templates/systemd/           user service templates
config/                      settings/MCP/versions examples
docs/                        architecture, manual steps, backup, troubleshooting
.github/workflows/           shellcheck + gitleaks
```

## Docs

- [docs/INDEX.md](docs/INDEX.md)
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- [docs/MANUAL-STEPS.md](docs/MANUAL-STEPS.md)
- [docs/BOT-ROLES.md](docs/BOT-ROLES.md)
- [docs/BACKUP.md](docs/BACKUP.md)
- [docs/CLEAN-VM-TEST.md](docs/CLEAN-VM-TEST.md)
- [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)
- [docs/FAQ.md](docs/FAQ.md)

## License

MIT for this repository's own scripts and templates. Orca, magpie, Claude Code, model providers, and third-party skill packs keep their own licenses; see [NOTICE](NOTICE).