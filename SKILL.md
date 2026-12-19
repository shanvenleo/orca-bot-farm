---
name: orca-bot-farm
description: Bootstrap and operate a multi-bot Orca farm on a Linux server (Claude Code + magpie): project workspaces, role bots (secretary/product/coding/review), shared project memory, nightly automations, MCP tools, and encrypted backups. Use when the user wants a remote bot team, an Orca multi-bot setup, multi-project bot memory, a one-command farm bootstrap, or asks to verify/back up/migrate such a farm.
---

# Orca Bot Farm

This skill sets up a **remote bot team** on a Linux server: Orca runs the bots, Claude Code is the agent, magpie is the model gateway, and every project is a folder with shared memory and a task inbox.

Tested on a clean Ubuntu 24.04 2C4G CVM on 2026-12-16; see `docs/CLEAN-VM-TEST.md`.

## Outcome

When done, the user has:

- Orca server bound to `127.0.0.1` as a systemd user service
- magpie gateway on loopback, routes to the user's model
- Project templates under `~/projects` (`_template`, `TEAM.md`, `NIGHTLY.md`, etc.)
- Shared `小助理` + template `产品`/`研发`/`评审`; per-project `产品-<project>`/`研发-<project>`/`评审-<project>` (L2), mapped in `bots.json`
- `产品-<project>` is the project total lead: requirements, architecture, prototype/UI, acceptance, feedback, progress; only excluded from writing code
- A nightly automation at 22:00 that reads `tasks/inbox.md` and dispatches work
- Optional MCP tools (CNB, Doubao Search, Figma) and optional skill packs
- Backup scripts for config and encrypted state

## Safety

- User-level binaries live in `~/.local/bin` and `~/.local/orca-server/bin`; add both to PATH in new shells (`export PATH="$HOME/.local/bin:$HOME/.local/orca-server/bin:$PATH"`) or use absolute paths. Non-login SSH shells may not include them.
- Use a **dedicated VM**, not a personal laptop. Bots run Claude Code with full tool access; treat them as having the server user's power.
- The bootstrap installs at the **user level** and does **not** enable passwordless sudo. Only `sudo loginctl enable-linger <user>` may be needed; ask before running it.
- Never bind Orca or magpie to a public interface. Keep `127.0.0.1`; expose PC access through Tailscale Serve (tailnet-only; the current only PC entry). An SSH tunnel is a fallback that needs reopening + a new loopback environment; phone access goes through Orca Relay.
- Never print or commit tokens, OAuth credentials, age private keys, or `~/.claude.json` contents.
- Do not create bots, connectors, or OAuth sign-ins on the user's behalf. Those are owner approval gates.

## Inputs to collect first

| Variable | Required | Notes |
|---|---|---|
| `MODEL_ID` | yes | e.g. `provider/model`; must exist in the gateway |
| `ORCA_TARBALL` | if Orca not installed | path to `orca-server-linux-x64.tar.gz` |
| `MAGPIE_BIN` | if magpie not installed | path to the magpie binary |
| `ANTHROPIC_BASE_URL` | no | default `http://127.0.0.1:3425` |
| `ANTHROPIC_AUTH_TOKEN` | no | gateway token; default `magpie` |
| `CNB_API_TOKEN`, `DOUBAO_SEARCH_API_KEY` | no | install MCP if both provided |
| `PROJECTS_DIR` | no | default `~/projects` |
| `ORCA_PORT` | no | default `16768` |
| `MAGPIE_PORT` | no | default `3426` |

Ask for these before changing the host. If the user does not have Orca/magpie installers, stop and explain that the skill cannot redistribute them.

## Setup workflow

1. **Inspect**: `bash scripts/doctor.sh` (read-only); confirm Linux, Python 3, Node/npm, disk, memory.
2. **Bootstrap**:
   ```bash
   MODEL_ID=... ORCA_TARBALL=... MAGPIE_BIN=... \
   ANTHROPIC_BASE_URL=... ANTHROPIC_AUTH_TOKEN=... \
   bash scripts/bootstrap.sh
   ```
   The script installs user-level services, merges settings (preserving `ANTHROPIC_BASE_URL` and `ANTHROPIC_AUTH_TOKEN`), renders project templates, installs optional MCP, and prints manual steps.
3. **Manual gate 1 — Orca account**: run `$ORCA_BIN auth login`; the owner approves in a browser. Pair the phone with `orca pair --mobile --relay` if needed.
4. **Manual gate 2 — first bot**: open the Orca desktop UI, switch to this host, create a bot named `小助理` (agent `claude`, where it runs = this host). Orca only allows the first bot via UI.
5. **Apply SOULs**:
   ```bash
   PROJECTS_DIR=~/projects ORCA_IDE=$ORCA_BIN bash ~/projects/apply-role-souls.sh
   ```
6. **Create shared template bots (optional)**: `产品`, `研发`, `评审` are templates; create them manually or via `小助理` offer cards. They do not take project work.
7. **Create project bots (L2)**: for each project, `new-project.sh` writes `bots.json`; create `产品-<project>`, `研发-<project>`, `评审-<project>` via offer cards/UI; run `apply-role-souls.sh` to inject project identity; `bot set` each high.
8. **Nightly automation**:
   ```bash
   ORCA_BIN=... PROJECTS_DIR=~/projects bash scripts/create-nightly-automation.sh
   ```
9. **Weekly memory audit** (optional but recommended):
   ```bash
   ORCA_BIN=... PROJECTS_DIR=~/projects bash scripts/create-memory-audit-automation.sh
   ```
10. **Verify**: `bash scripts/verify.sh`; expect services active, ports, models, shared + project bots, 1-2 automations, skills count. Then run a two-hop dispatch smoke test: `小助理 → 产品-<project> → 研发-<project> → 回传`, and `研发-<project> → 评审-<project> → 回传`.
11. **Optional**: Figma (`claude mcp login figma --no-browser`), Feishu (DM-only; only `小助理` gets a connector; DM verified; group optional/not configured; project bots stay internal; results go back to the current DM/thread), third-party skill packs (do not redistribute; install from upstream).

## Operating

- **Entry**: talk to `小助理` in Orca (desktop via Tailscale, or phone Relay).
- **New project**: `bash ~/projects/new-project.sh <name> "one-line goal"` writes `bots.json`; create the project bots, then `apply-role-souls.sh` + `bot set` high.
- **Add task**: append `- [ ] task (P0/P1/P2, output: ...)` to the project's `tasks/inbox.md`.
- **Morning**: read `reports/YYYY-MM-DD.md`, `STATUS.md`, and the secretary's chat summary.
- **Handoff**: use the project bot names from the project's `bots.json` (`/path/to/orca-ide orchestration send --to 'bot:<project-bot>' ...`).
- **Memory**: project facts go to the project's `memory/`; per-project bot `MEMORY.md` only this project/role.
- **Per-project bot sets (L2)**: shared `小助理` dispatches to `产品-<project>`; `产品-<project>` dispatches to `研发-<project>`/`评审-<project>`. The project bot's Home chat is the project work chat; Home is for dispatch/reporting.
- **MCP/skills**: optional; bots inherit the user-level Claude Code config.

## Backup

- Config: `bash scripts/export-config.sh` (no live secrets; safe for a private Git repo).
- State: `AGE_RECIPIENT=age1... bash scripts/export-state.sh` (encrypted; includes credentials and `settings.json`).
- Restore: `AGE_IDENTITY=... bash scripts/restore-state.sh <archive>`.
- Keep the age private key offline; never on the server.
- Preserve `ANTHROPIC_BASE_URL` and `ANTHROPIC_AUTH_TOKEN` in settings backups; dropping them makes Claude Code say “Not logged in”.

## Upgrade / auto-update

- Claude Code and magpie have built-in auto-update (`claude doctor`; `magpie update auto`).
- Orca has no built-in updater: use `scripts/orca-autoupdate.sh` (skips while a Claude agent runs; downloads via mirror first, default `https://gh-proxy.org/`, sha256 verified; rolls back on failure) plus a systemd user timer.
- Details, China GitHub mirror notes, and rollback: `docs/UPGRADE.md`.

## Troubleshooting

| Symptom | Check |
|---|---|
| Claude says “Not logged in” | `~/.claude/settings.json` has `ANTHROPIC_BASE_URL` and `ANTHROPIC_AUTH_TOKEN`; magpie is up |
| Bot list empty after restore | Orca credentials are machine-bound; re-login and recreate the first bot in UI |
| `bot create` refuses from shell | First bot must be created in UI; later offers must run from a bot chat |
| `no_active_sender_terminal` | Orchestration send must run inside a bot/Orca terminal, not a plain SSH shell |
| MCP server fails | `claude mcp list`; Figma needs OAuth; CNB/Doubao Search need token/key |
| Nightly run skipped | Precheck found no `- [ ]` tasks |
| High memory | ≤2 concurrent agents; each active agent starts MCP clients |

## Files

- `scripts/bootstrap.sh` — install/configure (user-level)
- `scripts/doctor.sh`, `scripts/verify.sh` — diagnostics
- `scripts/install-mcp.sh` — MCP from env tokens
- `scripts/create-nightly-automation.sh` — nightly automation
- `scripts/create-memory-audit-automation.sh` — weekly memory audit
- `scripts/export-config.sh`, `export-state.sh`, `restore-state.sh` — backup
- `scripts/orca-autoupdate.sh` — Orca server auto-update (mirror + sha256 + rollback)
- `templates/projects/` — projects, roles, TEAM, NIGHTLY
- `templates/systemd/` — user services
- `config/` — examples (settings, MCP, versions)
- `docs/` — architecture, manual steps, backup, upgrade, security

Do not silently change the user's model, gateway, account, or connectors. Ask first.