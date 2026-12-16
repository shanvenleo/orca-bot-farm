#!/usr/bin/env bash
# Create an age-encrypted state archive. Includes credentials; treat it as a secret.
# Usage: AGE_RECIPIENT=age1... bash export-state.sh
set -euo pipefail

if [ -n "${ORCA_SESSION_ID:-}${ORCA_TERMINAL_HANDLE:-}${ORCA_AGENT_HOOK_PORT:-}" ]; then
  echo "Refusing to stop Orca from inside an Orca session. Run from a plain shell." >&2
  exit 1
fi

: "${AGE_RECIPIENT:?set AGE_RECIPIENT to your age public key (age1...)}"
command -v age >/dev/null || { echo "age missing: sudo apt-get install -y age" >&2; exit 1; }

ORCA_SERVICE=${ORCA_SERVICE:-orca-serve.service}
MAGPIE_SERVICE=${MAGPIE_SERVICE:-magpie-gateway.service}
OUT=${OUT:-$HOME/orca-backups}
STAMP=$(date +%Y%m%d-%H%M%S)
WORK=$(mktemp -d)
restart() { systemctl --user start "$MAGPIE_SERVICE" "$ORCA_SERVICE" >/dev/null 2>&1 || true; }
trap 'restart; rm -rf "$WORK"' EXIT
umask 077

mkdir -p "$OUT" "$WORK"/{orca-config,orca-home,claude,magpie}
chmod 700 "$WORK"

echo "[1/6] stopping user services"
systemctl --user stop "$ORCA_SERVICE" "$MAGPIE_SERVICE" 2>/dev/null || true

echo "[2/6] orca state"
cp -a "$HOME/.config/orca/." "$WORK/orca-config/"
cp -a "$HOME/.orca/." "$WORK/orca-home/"

echo "[3/6] claude credentials + settings"
cp -a "$HOME/.claude/.credentials.json" "$HOME/.claude.json" "$WORK/claude/" 2>/dev/null || true
[ -f "$HOME/.claude/settings.json" ] && cp -a "$HOME/.claude/settings.json" "$WORK/claude/settings.json"
if [ "${INCLUDE_CLAUDE_PROJECTS:-1}" = "1" ] && [ -d "$HOME/.claude/projects" ]; then
  cp -a "$HOME/.claude/projects" "$WORK/claude/projects"
fi

echo "[4/6] magpie config (excluding caches)"
tar -C "$HOME/.config/magpie" -cf - \
  --exclude=runtimes --exclude=icons --exclude=gateway-conversations \
  --exclude='*.log' --exclude='*.lock' . | tar -C "$WORK/magpie" -xf -

echo "[5/6] encrypting"
tar -C "$WORK" -czf - . | age -r "$AGE_RECIPIENT" -o "$OUT/state-$STAMP.tar.gz.age"
chmod 600 "$OUT/state-$STAMP.tar.gz.age"

echo "[6/6] done; services restarted by trap"
echo "OK: $OUT/state-$STAMP.tar.gz.age"