#!/usr/bin/env bash
# Create the weekly memory-audit automation after the bots exist.
# Usage: ORCA_BIN=... BOT_NAME=小助理 PROJECTS_DIR=... bash create-memory-audit-automation.sh
set -euo pipefail

ORCA_BIN=${ORCA_BIN:-$HOME/.local/orca-server/bin/orca-ide}
BOT_NAME=${BOT_NAME:-小助理}
PROJECTS_DIR=${PROJECTS_DIR:-$HOME/projects}
NAME=${AUTOMATION_NAME:-每周记忆审计}

[ -x "$ORCA_BIN" ] || { echo "orca missing: $ORCA_BIN" >&2; exit 1; }
[ -f "$PROJECTS_DIR/memory_audit.sh" ] || { echo "missing $PROJECTS_DIR/memory_audit.sh" >&2; exit 1; }

if "$ORCA_BIN" automations list --json 2>/dev/null | python3 -c '
import json,sys
names=[a["name"] for a in json.load(sys.stdin)["result"]["automations"]]
sys.exit(0 if "'"$NAME"'" in names else 1)
'; then
  echo "automation already exists: $NAME"
  exit 0
fi

"$ORCA_BIN" automations create \
  --name "$NAME" \
  --bot "$BOT_NAME" \
  --trigger '0 21 * * 0' \
  --prompt "运行 bash $PROJECTS_DIR/memory_audit.sh；如果发现项目事实混入个人记忆，按 TEAM.md 迁回项目 memory，并让对应 bot 用 bot memory forget 清理个人 MEMORY.md；最后汇报审计结果。" \
  --runs-in chat \
  --results-to chat \
  --json