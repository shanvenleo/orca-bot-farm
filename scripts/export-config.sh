#!/usr/bin/env bash
# Create an UNENCRYPTED config archive (no live secrets). Safe for a private Git repo.
# Usage: OUT=$HOME/orca-backups bash export-config.sh
set -euo pipefail
export PATH="$HOME/.local/bin:$HOME/.local/orca-server/bin:$PATH"

PROJECTS_DIR=${PROJECTS_DIR:-$HOME/projects}
ORCA_BIN=${ORCA_BIN:-$HOME/.local/orca-server/bin/orca-ide}
export ORCA_BIN
CLAUDE_DIR=${CLAUDE_DIR:-$HOME/.claude}
OUT=${OUT:-$HOME/orca-backups}
STAMP=$(date +%Y%m%d-%H%M%S)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
umask 077

mkdir -p "$OUT" "$WORK"/{projects,bots,claude,systemd,orca/automations,skills}

echo "[1/7] projects"
cp -a "$PROJECTS_DIR/." "$WORK/projects/"

echo "[2/7] bot homes (SOUL/MEMORY/memory only)"
for d in "$HOME"/.orca/bots/bot*; do
  [ -f "$d/bot.json" ] || continue
  name=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1], encoding="utf-8"))["name"])' "$d/bot.json" 2>/dev/null) || continue
  mkdir -p "$WORK/bots/$name"
  for f in SOUL.md MEMORY.md AGENTS.md CLAUDE.md bot.json; do
    [ -f "$d/$f" ] && cp -a "$d/$f" "$WORK/bots/$name/"
  done
  [ -d "$d/memory" ] && cp -a "$d/memory" "$WORK/bots/$name/memory"
done

echo "[3/7] claude settings + skills"
if [ -f "$CLAUDE_DIR/settings.json" ]; then
  python3 - "$CLAUDE_DIR/settings.json" "$WORK/claude/settings.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
env = d.get("env", {})
if "ANTHROPIC_AUTH_TOKEN" in env:
    env["ANTHROPIC_AUTH_TOKEN"] = "${ANTHROPIC_AUTH_TOKEN}"
json.dump(d, open(sys.argv[2], "w", encoding="utf-8"), ensure_ascii=False, indent=2)
PY
fi
[ -d "$CLAUDE_DIR/skills" ] && cp -a "$CLAUDE_DIR/skills/." "$WORK/skills/"

echo "[4/7] sanitized MCP definitions"
python3 - "$HOME/.claude.json" "$WORK/claude/mcp-servers.json" <<'PY'
import json, os, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
out = {}
for name, v in (data.get("mcpServers") or {}).items():
    x = {k: val for k, val in v.items() if k != "env"}
    if v.get("env"):
        env = {}
        for k in v["env"]:
            env[k] = "${CNB_API_TOKEN}" if (name == "cnb" and k == "API_TOKEN") else "${" + k + "}"
        x["env"] = env
    out[name] = x
json.dump({"mcpServers": out}, open(sys.argv[2], "w", encoding="utf-8"), ensure_ascii=False, indent=2)
PY

echo "[5/7] systemd units"
cp -a "$HOME/.config/systemd/user/orca-serve.service" "$HOME/.config/systemd/user/magpie-gateway.service" "$WORK/systemd/" 2>/dev/null || true

echo "[6/7] bots + automations"
[ -x "$ORCA_BIN" ] && "$ORCA_BIN" bot list --json > "$WORK/orca/bots.json" || true
if [ -x "$ORCA_BIN" ]; then
  "$ORCA_BIN" automations list --json > "$WORK/orca/automations/list.json" 2>/dev/null || true
  python3 - "$WORK/orca/automations/list.json" "$WORK/orca/automations" <<'PY'
import json, os, subprocess, sys
try:
    data = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception:
    sys.exit(0)
for a in data.get("result", {}).get("automations", []):
    name = "".join(c if c.isalnum() or c in "._-" else "_" for c in a["name"])
    p = subprocess.run([os.environ.get("ORCA_BIN", os.path.expanduser("~/.local/orca-server/bin/orca-ide")),
                        "automations", "show", a["id"], "--json"], capture_output=True, text=True)
    open(os.path.join(sys.argv[2], name + ".json"), "w", encoding="utf-8").write(p.stdout)
PY
fi

echo "[7/7] versions"
{
  echo "# generated $(date -Is)"
  echo "orca: $([ -x "$ORCA_BIN" ] && "$ORCA_BIN" --version 2>/dev/null)"
  echo "claude: $(claude --version 2>/dev/null | head -1)"
  echo "magpie: $($HOME/.local/bin/magpie --version 2>/dev/null)"
  echo "node: $(node -v 2>/dev/null)"
  echo "npm: $(npm -v 2>/dev/null)"
  echo "bun: $(bun -v 2>/dev/null)"
  echo "model: $(python3 -c 'import json,os; print(json.load(open(os.path.expanduser("~/.claude/settings.json"))).get("model",""))' 2>/dev/null)"
  uname -a
} > "$WORK/VERSIONS.txt"

tar -czf "$OUT/config-$STAMP.tar.gz" -C "$WORK" .
chmod 600 "$OUT/config-$STAMP.tar.gz"
echo "OK: $OUT/config-$STAMP.tar.gz"