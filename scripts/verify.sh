#!/usr/bin/env bash
# Health check for an Orca bot farm. Safe to run repeatedly.
set -uo pipefail
export PATH="$HOME/.local/bin:$HOME/.local/orca-server/bin:$PATH"

ORCA_BIN=${ORCA_BIN:-$HOME/.local/orca-server/bin/orca-ide}
ORCA_SERVICE=${ORCA_SERVICE:-orca-serve.service}
MAGPIE_SERVICE=${MAGPIE_SERVICE:-magpie-gateway.service}
ORCA_PORT=${ORCA_PORT:-16768}
MAGPIE_PORT=${MAGPIE_PORT:-3426}
MAGPIE_HTTP_PORT=${MAGPIE_HTTP_PORT:-3425}
PROJECTS_DIR=${PROJECTS_DIR:-$HOME/projects}

echo "== services =="
systemctl --user is-active "$ORCA_SERVICE" "$MAGPIE_SERVICE" 2>/dev/null || true

echo "== ports =="
ss -tlnp 2>/dev/null | grep -E ":(${ORCA_PORT}|${MAGPIE_PORT}|${MAGPIE_HTTP_PORT})\b" || echo "MISSING ports"

echo "== claude settings keys =="
python3 - "$HOME/.claude/settings.json" <<'PY'
import json, sys
try:
    d = json.load(open(sys.argv[1], encoding="utf-8"))
    env = d.get("env", {})
    for k in ("ANTHROPIC_BASE_URL", "ANTHROPIC_AUTH_TOKEN"):
        print(k, "OK" if env.get(k) else "MISSING")
    print("model", d.get("model", "MISSING"))
except Exception as e:
    print("settings FAIL", e)
PY

echo "== magpie models =="
TOKEN=${MAGPIE_TOKEN:-$(python3 - <<'PY'
import json, os
try:
    d = json.load(open(os.path.expanduser("~/.claude/settings.json"), encoding="utf-8"))
    print(d.get("env", {}).get("ANTHROPIC_AUTH_TOKEN", ""))
except Exception:
    print("")
PY
)}
if [ -n "$TOKEN" ]; then
  if curl -fsS -m 5 -H "Authorization: Bearer $TOKEN" "http://127.0.0.1:${MAGPIE_HTTP_PORT}/v1/models" >/dev/null 2>&1; then
    echo "ok"
  else
    echo "FAIL"
  fi
else
  echo "skip (no token)"
fi

echo "== bots =="
if [ -x "$ORCA_BIN" ]; then
  "$ORCA_BIN" bot list --json 2>/dev/null | python3 -c '
import json,sys
try:
    b=json.load(sys.stdin)["result"]["bots"]
    print(len(b), [x["name"] for x in b])
    if not b: print("0 bots: create the first bot in the Orca desktop UI")
except Exception as e:
    print("FAIL", e)
'
else
  echo "orca missing: $ORCA_BIN"
fi

echo "== automations =="
if [ -x "$ORCA_BIN" ]; then
  "$ORCA_BIN" automations list --json 2>/dev/null | python3 -c '
import json,sys
try:
    print([a["name"] for a in json.load(sys.stdin)["result"]["automations"]])
except Exception as e:
    print("FAIL", e)
'
fi

echo "== MCP =="
if command -v claude >/dev/null 2>&1; then
  timeout 90 claude mcp list 2>&1 | tail -6 || true
else
  echo "claude missing"
fi

echo "== skills =="
find "$HOME/.claude/skills" -maxdepth 2 -name SKILL.md 2>/dev/null | wc -l

echo "== projects =="
[ -d "$PROJECTS_DIR" ] && ls -1 "$PROJECTS_DIR" | head -20 || echo "missing $PROJECTS_DIR"

echo "== linger =="
loginctl show-user "$USER" -p Linger 2>/dev/null || true

echo "== resources =="
free -h 2>/dev/null | head -2
df -h / 2>/dev/null | tail -1