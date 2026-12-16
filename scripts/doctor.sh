#!/usr/bin/env bash
# Diagnose a fresh or broken installation and print next steps.
set -uo pipefail
export PATH="$HOME/.local/bin:$HOME/.local/orca-server/bin:$PATH"

ORCA_BIN=${ORCA_BIN:-$HOME/.local/orca-server/bin/orca-ide}
PROJECTS_DIR=${PROJECTS_DIR:-$HOME/projects}
fail=0
ok() { printf '  ok   %s\n' "$*"; }
bad() { printf '  FAIL %s\n' "$*"; fail=1; }

echo "== commands =="
for c in python3 curl tar node npm claude; do
  command -v "$c" >/dev/null 2>&1 && ok "$c" || bad "$c missing"
done

echo "== binaries =="
[ -x "$ORCA_BIN" ] && ok "orca $("$ORCA_BIN" --version 2>/dev/null)" || bad "orca missing at $ORCA_BIN"
[ -x "$HOME/.local/bin/magpie" ] && ok "magpie $("$HOME/.local/bin/magpie" --version 2>/dev/null)" || bad "magpie missing at ~/.local/bin/magpie"

echo "== settings =="
python3 - "$HOME/.claude/settings.json" <<'PY'
import json, sys
try:
    d = json.load(open(sys.argv[1], encoding="utf-8")); env = d.get("env", {})
    print("  model:", d.get("model", "MISSING"))
    for k in ("ANTHROPIC_BASE_URL", "ANTHROPIC_AUTH_TOKEN"):
        print(" ", k, "OK" if env.get(k) else "MISSING (claude will say Not logged in)")
except Exception as e:
    print("  settings FAIL:", e)
PY

echo "== services =="
systemctl --user is-active orca-serve.service magpie-gateway.service 2>/dev/null || bad "user services not active"
loginctl show-user "$USER" -p Linger 2>/dev/null || true

echo "== projects =="
[ -d "$PROJECTS_DIR/_template" ] && ok "$PROJECTS_DIR/_template" || bad "$PROJECTS_DIR/_template missing"
[ -f "$PROJECTS_DIR/TEAM.md" ] && ok "$PROJECTS_DIR/TEAM.md" || bad "$PROJECTS_DIR/TEAM.md missing"
[ -x "$PROJECTS_DIR/new-project.sh" ] && ok "new-project.sh" || bad "new-project.sh missing"

echo "== bots/automations =="
if [ -x "$ORCA_BIN" ]; then
  "$ORCA_BIN" bot list --json 2>/dev/null | python3 -c 'import json,sys; b=json.load(sys.stdin)["result"]["bots"]; print("  bots:", [x["name"] for x in b])'
  "$ORCA_BIN" automations list --json 2>/dev/null | python3 -c 'import json,sys; print("  automations:", [x["name"] for x in json.load(sys.stdin)["result"]["automations"]])'
fi

echo "== resources =="
free -h 2>/dev/null | head -2
df -h / 2>/dev/null | tail -1

echo
if [ "$fail" = "0" ]; then
  echo "doctor: basic checks passed; run scripts/verify.sh for the full health check"
else
  echo "doctor: fix the FAIL lines, then re-run"
fi