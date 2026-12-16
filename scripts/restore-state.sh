#!/usr/bin/env bash
# Restore an encrypted state archive onto this host.
# Usage: AGE_IDENTITY=/path/to/age.key bash restore-state.sh state-*.tar.gz.age
set -euo pipefail

if [ -n "${ORCA_SESSION_ID:-}${ORCA_TERMINAL_HANDLE:-}${ORCA_AGENT_HOOK_PORT:-}" ]; then
  echo "Refusing to stop Orca from inside an Orca session. Run from a plain shell." >&2
  exit 1
fi
: "${1:?usage: restore-state.sh <state-*.tar.gz.age>}"
: "${AGE_IDENTITY:?set AGE_IDENTITY to the age private key file}"
command -v age >/dev/null || { echo "age missing: sudo apt-get install -y age" >&2; exit 1; }

ARCHIVE=$1
[ -f "$ARCHIVE" ] || { echo "not found: $ARCHIVE" >&2; exit 1; }
ORCA_SERVICE=${ORCA_SERVICE:-orca-serve.service}
MAGPIE_SERVICE=${MAGPIE_SERVICE:-magpie-gateway.service}

WORK=$(mktemp -d)
restart() { systemctl --user start "$MAGPIE_SERVICE" "$ORCA_SERVICE" >/dev/null 2>&1 || true; }
trap 'restart; rm -rf "$WORK"' EXIT

echo "[1/5] stopping user services"
systemctl --user stop "$ORCA_SERVICE" "$MAGPIE_SERVICE" 2>/dev/null || true

echo "[2/5] decrypting"
age -d -i "$AGE_IDENTITY" "$ARCHIVE" | tar -C "$WORK" -xzf -

echo "[3/5] backing up current state"
STAMP=$(date +%Y%m%d-%H%M%S)
for d in "$HOME/.config/orca" "$HOME/.orca" "$HOME/.config/magpie"; do
  [ -e "$d" ] && cp -a "$d" "$d.bak-$STAMP"
done

echo "[4/5] restoring"
mkdir -p "$HOME/.config/orca" "$HOME/.orca" "$HOME/.config/magpie" "$HOME/.claude"
cp -a "$WORK/orca-config/." "$HOME/.config/orca/"
cp -a "$WORK/orca-home/." "$HOME/.orca/"
[ -f "$WORK/claude/.credentials.json" ] && cp -a "$WORK/claude/.credentials.json" "$HOME/.claude/.credentials.json"
[ -f "$WORK/claude/.claude.json" ] && cp -a "$WORK/claude/.claude.json" "$HOME/.claude.json"
[ -f "$WORK/claude/settings.json" ] && cp -a "$WORK/claude/settings.json" "$HOME/.claude/settings.json"
if [ -d "$WORK/claude/projects" ]; then
  mkdir -p "$HOME/.claude/projects"
  cp -a "$WORK/claude/projects/." "$HOME/.claude/projects/"
fi
cp -a "$WORK/magpie/." "$HOME/.config/magpie/"
chmod 600 "$HOME/.claude.json" "$HOME/.claude/.credentials.json" "$HOME/.claude/settings.json" 2>/dev/null || true

echo "[5/5] done; services restarted by trap"
cat <<'TXT'
Restored. Next:
  bash scripts/verify.sh

Manual items that cannot be copied:
  - Orca account login + phone Relay pairing
  - first bot via the Orca desktop UI (if bot list is empty)
  - Figma OAuth and Feishu connectors
  - apply-role-souls.sh and recreate-nightly-automation.sh
TXT