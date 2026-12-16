#!/usr/bin/env bash
# Create the nightly automation after the bots exist.
# Usage: ORCA_BIN=... BOT_NAME=小助理 PROJECTS_DIR=... bash create-nightly-automation.sh
set -euo pipefail

ORCA_BIN=${ORCA_BIN:-$HOME/.local/orca-server/bin/orca-ide}
BOT_NAME=${BOT_NAME:-小助理}
PROJECTS_DIR=${PROJECTS_DIR:-$HOME/projects}
NAME=${AUTOMATION_NAME:-夜间项目任务}

[ -x "$ORCA_BIN" ] || { echo "orca missing: $ORCA_BIN" >&2; exit 1; }
[ -f "$PROJECTS_DIR/NIGHTLY.md" ] || { echo "missing $PROJECTS_DIR/NIGHTLY.md" >&2; exit 1; }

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
  --trigger '0 22 * * *' \
  --prompt "执行夜间流程：先读 $PROJECTS_DIR/NIGHTLY.md，严格按其中步骤处理所有项目，最后按里面的格式用中文汇报。" \
  --runs-in chat \
  --results-to chat \
  --precheck "bash $PROJECTS_DIR/nightly-precheck.sh" \
  --json