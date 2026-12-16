# Clean VM test — 2026-12-16

## Host

- Tencent Cloud CVM **spot** instance (`SPOTPAID`), S9.MEDIUM4: 2 vCPU / 4 GiB RAM / 40 GB SSD
- Ubuntu 24.04 LTS (UEFI), kernel 6.8
- Node 24.24.0, npm 11.21.3
- Loopback-only Orca/magpie; SSH access from an existing jump host

## Inputs

- Orca headless tarball 1.4.309
- magpie binary 0.1.6157
- `MODEL_ID=baidu-qianfan/deepseek-v4.1-flash-1017[1m]`
- magpie config restored from an existing host (providers/keys); no CNB token / Doubao Search key

## Result

- `bootstrap.sh` completed: Claude Code 2.1.346, Orca 1.4.309, magpie, systemd user units, settings merge, project templates
- `orca-serve` and `magpie-gateway` **active**
- Ports `127.0.0.1:16768`, `:3425`, `:3426` listening
- Settings contain `ANTHROPIC_BASE_URL` + `ANTHROPIC_AUTH_TOKEN`; model set
- magpie `/v1/models` returns the configured model
- `claude -p "只回复：OK"` returned `OK` (custom model warning only)
- `scripts/verify.sh` and `scripts/doctor.sh` pass
- `new-project.sh demo-vm` created `CLAUDE.md`, `STATUS.md`, `bots.json` (`产品-demo-vm` / `研发-demo-vm` / `评审-demo-vm`), memory/tasks/reports/docs
- Expected empty: bots 0 (first bot is UI-gated), automations 0, MCP 0 (tokens skipped), skills 0 (not bundled)

## Issues found and fixed

1. **npm global prefix EACCES**: non-root `npm install -g` tried `/usr/lib/node_modules`. Bootstrap now detects a non-writable global prefix and sets `npm config set prefix "$HOME/.local"`, then exports `~/.local/bin` in PATH.
2. **Non-login SSH PATH**: `claude`/`orca-ide` live in `~/.local/bin` and `~/.local/orca-server/bin`; non-login shells did not include them. `verify.sh`, `doctor.sh`, `install-mcp.sh`, `export-config.sh` now prepend both; docs tell users to add them to PATH.

## Not tested here

- Orca account login / first bot UI / offer cards
- CNB token / Doubao Search key
- Figma OAuth, Feishu DM
- Tailscale Serve / SSH tunnel entry
- Full L2 bot chain (tested on the private host)

## Cleanup

The spot VM was terminated after the test; the dedicated security group and imported key pair were deleted. No test cloud resources remain.