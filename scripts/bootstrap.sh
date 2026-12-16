#!/usr/bin/env bash
# Bootstrap a user-level Orca + magpie + Claude Code bot farm on Linux.
# Run as the target non-root user. No passwordless sudo required.
#
# Required:
#   MODEL_ID                     e.g. your-provider/your-model
#   ORCA_TARBALL                 path to orca-server-linux-x64.tar.gz (if ORCA_BIN missing)
#   MAGPIE_BIN                   path to the magpie binary (if ~/.local/bin/magpie missing)
# Optional:
#   ANTHROPIC_BASE_URL           default http://127.0.0.1:3425
#   ANTHROPIC_AUTH_TOKEN         default "magpie" (local gateway token)
#   CNB_API_TOKEN, DOUBAO_SEARCH_API_KEY  install MCP servers if both set
#   PROJECTS_DIR                 default $HOME/projects
#   ORCA_DIR                     default $HOME/.local/orca-server
#   ORCA_PORT                    default 16768
#   MAGPIE_PORT                  default 3426
#   CLAUDE_VERSION               default 2.1.346
set -euo pipefail

: "${MODEL_ID:?set MODEL_ID (for example: your-provider/your-model)}"
ANTHROPIC_BASE_URL=${ANTHROPIC_BASE_URL:-http://127.0.0.1:3425}
ANTHROPIC_AUTH_TOKEN=${ANTHROPIC_AUTH_TOKEN:-magpie}
PROJECTS_DIR=${PROJECTS_DIR:-$HOME/projects}
ORCA_DIR=${ORCA_DIR:-$HOME/.local/orca-server}
ORCA_BIN=${ORCA_BIN:-$ORCA_DIR/bin/orca-ide}
ORCA_PORT=${ORCA_PORT:-16768}
MAGPIE_PORT=${MAGPIE_PORT:-3426}
CLAUDE_VERSION=${CLAUDE_VERSION:-2.1.346}
REPO_DIR=$(cd "$(dirname "$0")/.." && pwd)

log() { printf '\n== %s ==\n' "$*"; }

log "checks"
[ "$(uname -s)" = "Linux" ] || { echo "Linux only" >&2; exit 1; }
for c in python3 tar curl openssl; do command -v "$c" >/dev/null || { echo "missing: $c" >&2; exit 1; }; done
echo "user=$USER home=$HOME"

log "claude code"
export PATH="$HOME/.local/bin:$PATH"
if ! command -v claude >/dev/null 2>&1; then
  if command -v npm >/dev/null 2>&1; then
    if [ ! -w "$(npm prefix -g 2>/dev/null)" ]; then
      npm config set prefix "$HOME/.local"
      export PATH="$HOME/.local/bin:$PATH"
    fi
    npm install -g "@anthropic-ai/claude-code@${CLAUDE_VERSION}"
  else
    echo "claude and npm are missing; install Node.js first" >&2; exit 1
  fi
fi
claude --version || true

log "orca"
if [ ! -x "$ORCA_BIN" ]; then
  : "${ORCA_TARBALL:?set ORCA_TARBALL=/path/to/orca-server-linux-x64.tar.gz}"
  TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
  tar -xzf "$ORCA_TARBALL" -C "$TMP"
  FOUND=$(find "$TMP" -type f -path "*/bin/orca-ide" | head -1 || true)
  [ -n "$FOUND" ] || { echo "orca-ide not found in tarball" >&2; exit 1; }
  SRC=$(cd "$(dirname "$FOUND")/.." && pwd)
  rm -rf "$ORCA_DIR"; mkdir -p "$ORCA_DIR"
  cp -a "$SRC/." "$ORCA_DIR/"
fi
[ -x "$ORCA_BIN" ] && echo "orca: $("$ORCA_BIN" --version 2>/dev/null || echo unknown)"

log "magpie"
if [ ! -x "$HOME/.local/bin/magpie" ]; then
  : "${MAGPIE_BIN:?set MAGPIE_BIN=/path/to/magpie}"
  install -Dm755 "$MAGPIE_BIN" "$HOME/.local/bin/magpie"
fi
mkdir -p "$HOME/.config/magpie"
if [ ! -f "$HOME/.config/magpie/web-key" ]; then
  openssl rand -hex 24 > "$HOME/.config/magpie/web-key"
  chmod 600 "$HOME/.config/magpie/web-key"
fi

log "claude settings (keeps ANTHROPIC_BASE_URL / ANTHROPIC_AUTH_TOKEN)"
mkdir -p "$HOME/.claude"
MODEL_ID="$MODEL_ID" ANTHROPIC_BASE_URL="$ANTHROPIC_BASE_URL" ANTHROPIC_AUTH_TOKEN="$ANTHROPIC_AUTH_TOKEN" \
python3 - "$HOME/.claude/settings.json" <<'PY'
import json, os, sys, time, shutil
p = sys.argv[1]
d = {}
if os.path.exists(p):
    shutil.copy2(p, p + ".bak-" + time.strftime("%Y%m%d-%H%M%S"))
    try: d = json.load(open(p, encoding="utf-8"))
    except Exception: d = {}
env = d.setdefault("env", {})
model = os.environ["MODEL_ID"]
d["model"] = model
env["ANTHROPIC_BASE_URL"] = os.environ["ANTHROPIC_BASE_URL"]
env["ANTHROPIC_AUTH_TOKEN"] = os.environ["ANTHROPIC_AUTH_TOKEN"]
for k in ("ANTHROPIC_DEFAULT_HAIKU_MODEL","ANTHROPIC_DEFAULT_SONNET_MODEL","ANTHROPIC_DEFAULT_OPUS_MODEL","ANTHROPIC_SMALL_FAST_MODEL"):
    env[k] = model
json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print("settings updated:", p)
PY

log "systemd user units"
mkdir -p "$HOME/.config/systemd/user"
render() {
  local tpl=$1 out=$2
  python3 - "$tpl" "$out" "$HOME" "$ORCA_BIN" "$ORCA_PORT" "$HOME/.local/bin/magpie" "$MAGPIE_PORT" <<'PY'
import sys
tpl, out, home, orca_bin, orca_port, magpie_bin, magpie_port = sys.argv[1:8]
s = open(tpl, encoding="utf-8").read()
for a, b in (("__HOME__", home), ("__ORCA_BIN__", orca_bin), ("__ORCA_PORT__", orca_port),
             ("__MAGPIE_BIN__", magpie_bin), ("__MAGPIE_PORT__", magpie_port)):
    s = s.replace(a, b)
open(out, "w", encoding="utf-8", newline="\n").write(s)
PY
}
render "$REPO_DIR/templates/systemd/orca-serve.service.in" "$HOME/.config/systemd/user/orca-serve.service"
render "$REPO_DIR/templates/systemd/magpie-gateway.service.in" "$HOME/.config/systemd/user/magpie-gateway.service"
systemctl --user daemon-reload
systemctl --user enable --now magpie-gateway.service orca-serve.service

log "linger"
if [ "$(loginctl show-user "$USER" -p Linger 2>/dev/null | cut -d= -f2)" != "yes" ]; then
  echo "Run once to survive logout/reboot: sudo loginctl enable-linger $USER"
fi

log "project templates"
mkdir -p "$PROJECTS_DIR"
cp -a -n "$REPO_DIR/templates/projects/." "$PROJECTS_DIR/" 2>/dev/null || true
PROJECTS_DIR="$PROJECTS_DIR" ORCA_IDE="$ORCA_BIN" MODEL_ID="$MODEL_ID" python3 - "$PROJECTS_DIR" <<'PY'
import os, sys
root = sys.argv[1]
repl = {"__PROJECTS_DIR__": os.environ["PROJECTS_DIR"], "__ORCA_IDE__": os.environ["ORCA_IDE"], "__MODEL_ID__": os.environ["MODEL_ID"]}
for dirpath, _, files in os.walk(root):
    if "_roles" in dirpath.split(os.sep):
        continue  # roles stay as templates; apply-role-souls.sh renders them
    for fn in files:
        if not fn.endswith(".md"):
            continue
        p = os.path.join(dirpath, fn)
        s = open(p, encoding="utf-8").read()
        for a,b in repl.items(): s = s.replace(a,b)
        open(p, "w", encoding="utf-8", newline="\n").write(s)
PY
chmod +x "$PROJECTS_DIR"/*.sh 2>/dev/null || true

log "mcp (optional)"
if [ -n "${CNB_API_TOKEN:-}" ] && [ -n "${DOUBAO_SEARCH_API_KEY:-}" ]; then
  CNB_API_TOKEN="$CNB_API_TOKEN" DOUBAO_SEARCH_API_KEY="$DOUBAO_SEARCH_API_KEY" bash "$REPO_DIR/scripts/install-mcp.sh"
else
  echo "skip: set CNB_API_TOKEN and DOUBAO_SEARCH_API_KEY, then run scripts/install-mcp.sh"
fi

log "manual steps (must be done by the owner)"
echo 'Add to PATH in new shells: export PATH="$HOME/.local/bin:$HOME/.local/orca-server/bin:$PATH"'
cat <<EOF
1. Orca login:        $ORCA_BIN auth login
2. Open Orca desktop, switch to this host, create the first bot: 小助理
3. Apply role SOULs:  PROJECTS_DIR=$PROJECTS_DIR ORCA_IDE=$ORCA_BIN bash $PROJECTS_DIR/apply-role-souls.sh
4. Shared templates:  create 产品 / 研发 / 评审 via UI or offer cards (templates only)
5. Project bots:      new-project.sh writes bots.json; create 产品-<project>/研发-<project>/评审-<project>, then apply SOULs + bot set high
6. Figma (optional):  claude mcp login figma --no-browser
7. Feishu (optional; DM-only, only 小助理 gets a connector; group not configured): Orca UI → Connectors → Feishu
8. Nightly automation: bash $REPO_DIR/scripts/create-nightly-automation.sh
9. Weekly audit:      bash $REPO_DIR/scripts/create-memory-audit-automation.sh
10. Verify:            bash $REPO_DIR/scripts/verify.sh
EOF