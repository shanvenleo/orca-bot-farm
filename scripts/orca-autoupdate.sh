#!/usr/bin/env bash
# Orca server auto-update from GitHub releases (stablyai/orca).
# - skips when a newer release exists but a Claude agent process is running
# - downloads via a GitHub mirror first (default https://gh-proxy.org/; override
#   with ORCA_UPDATE_MIRROR, empty = direct github.com), then verifies sha256
# - verifies the binary after restart and rolls back on failure
#
# Env overrides:
#   ORCA_DIR            Orca install dir             (default $HOME/.local/orca-server)
#   ORCA_SERVICE        systemd user service         (default orca-serve.service)
#   ORCA_UPDATE_MIRROR  GitHub mirror prefix         (default https://gh-proxy.org/)
#   ORCA_UPDATE_CACHE   cache dir <tag>/files        (default $HOME/orca-updates)
#   ORCA_BACKUP_DIR     pre-upgrade state tar dir    (default $HOME/orca-backups)
#   ORCA_SUDO           e.g. "sudo -n" when ORCA_DIR is root-owned (/opt/orca-server)
#   ORCA_UPDATE_LOG     log file                     (default ~/.config/orca/update.log)
set -euo pipefail
export PATH="/usr/local/bin:/usr/bin:/bin:$PATH"

REPO=stablyai/orca
ORCA_DIR=${ORCA_DIR:-$HOME/.local/orca-server}
SERVICE=${ORCA_SERVICE:-orca-serve.service}
MIRROR=${ORCA_UPDATE_MIRROR-https://gh-proxy.org/}
CACHE_ROOT=${ORCA_UPDATE_CACHE:-$HOME/orca-updates}
BACKUP_DIR=${ORCA_BACKUP_DIR:-$HOME/orca-backups}
SUDO=${ORCA_SUDO:-}
LOG=${ORCA_UPDATE_LOG:-$HOME/.config/orca/update.log}
mkdir -p "$(dirname "$LOG")"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >> "$LOG"; }

as_root() {
  # ORCA_SUDO may be "sudo -n" (two words)
  # shellcheck disable=SC2086
  if [ -n "$SUDO" ]; then $SUDO "$@"; else "$@"; fi
}

# Avoid two runs at once.
exec 9>"$(dirname "$LOG")/autoupdate.lock"
flock -n 9 || exit 0

CUR=$(awk '/^orca /{print $2}' "$ORCA_DIR/VERSION" 2>/dev/null || true)
[ -n "$CUR" ] || { log "cannot read current version from $ORCA_DIR/VERSION"; exit 1; }

REL=$(curl -fsSL -m 20 "https://api.github.com/repos/$REPO/releases/latest") \
  || { log "github api unreachable, skip"; exit 0; }
TAG=$(printf '%s' "$REL" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("tag_name",""))')
NEW=${TAG#v}
[ -n "$NEW" ] || { log "no tag_name in latest release, skip"; exit 0; }

# Same version, or local is newer than latest: nothing to do.
if [ "$NEW" = "$CUR" ] || [ "$(printf '%s\n%s\n' "$CUR" "$NEW" | sort -V | tail -1)" = "$CUR" ]; then
  exit 0
fi

# Skip while a Claude agent is running (bot task / chat / automation in flight).
ACTIVE=$(pgrep -af '(@anthropic-ai/claude-code|/claude(\.exe)?( |$)|^claude(\.exe)?( |$))' \
  | grep -vE 'orca-autoupdate' || true)
if [ -n "$ACTIVE" ]; then
  log "update $CUR -> $NEW available but a Claude agent is running; skip until next run"
  exit 0
fi

log "updating $CUR -> $NEW"
BASE="https://github.com/$REPO/releases/download/$TAG"
CACHE="$CACHE_ROOT/$TAG"
if [ -f "$CACHE/orca-server-linux-x64.tar.gz" ] && [ -f "$CACHE/orca-server-sha256sums.txt" ]; then
  cp "$CACHE/orca-server-linux-x64.tar.gz" "$TMP/orca-server-linux-x64.tar.gz"
  cp "$CACHE/orca-server-sha256sums.txt" "$TMP/sums.txt"
  log "using cached tarball $CACHE"
else
  if [ -n "$MIRROR" ] && curl -fsSL -m 600 --retry 2 -o "$TMP/orca-server-linux-x64.tar.gz" "${MIRROR}${BASE}/orca-server-linux-x64.tar.gz"; then
    log "downloaded tarball via mirror $MIRROR"
  else
    log "mirror download failed, trying github directly"
    curl -fsSL -m 1800 --retry 2 -o "$TMP/orca-server-linux-x64.tar.gz" "$BASE/orca-server-linux-x64.tar.gz" \
      || { log "download tarball failed"; exit 1; }
  fi
  curl -fsSL -m 60 --retry 2 -o "$TMP/sums.txt" "$BASE/orca-server-sha256sums.txt" \
    || curl -fsSL -m 60 --retry 2 -o "$TMP/sums.txt" "${MIRROR}${BASE}/orca-server-sha256sums.txt" \
    || { log "download checksums failed"; exit 1; }
fi
( cd "$TMP" && grep 'orca-server-linux-x64.tar.gz$' sums.txt | sha256sum -c - ) >/dev/null \
  || { log "sha256 check failed"; exit 1; }

mkdir -p "$TMP/x"
tar -xzf "$TMP/orca-server-linux-x64.tar.gz" -C "$TMP/x" || { log "tar extract failed"; exit 1; }
FOUND=$(find "$TMP/x" -type f -path '*/bin/orca-ide' | head -1)
[ -n "$FOUND" ] || { log "no bin/orca-ide in tarball"; exit 1; }
ROOT=$(cd "$(dirname "$FOUND")/.." && pwd)

BACKUP="$ORCA_DIR.bak-$CUR"

rollback() {
  systemctl --user stop "$SERVICE" 2>/dev/null || true
  if [ -d "$BACKUP" ]; then
    as_root rm -rf "$ORCA_DIR"
    as_root mv "$BACKUP" "$ORCA_DIR"
  fi
  systemctl --user start "$SERVICE" 2>/dev/null || true
}

systemctl --user stop "$SERVICE"

# Pre-upgrade copy of Orca state (0600) for schema rollback if ever needed.
mkdir -p "$BACKUP_DIR"
if [ -d "$HOME/.config/orca" ]; then
  ( umask 077; tar -czf "$BACKUP_DIR/orca-config-pre-$CUR.tar.gz" -C "$HOME/.config" orca ) \
    || log "warn: state snapshot failed (continuing)"
fi

as_root rm -rf "$BACKUP"
if ! as_root mv "$ORCA_DIR" "$BACKUP" || ! as_root cp -a "$ROOT" "$ORCA_DIR"; then
  log "install step failed, restoring $CUR"
  rollback
  exit 1
fi
if [ -n "$SUDO" ] && ! as_root chown -R root:root "$ORCA_DIR"; then
  log "chown failed, restoring $CUR"
  rollback
  exit 1
fi
systemctl --user start "$SERVICE"

OK=0
for _ in $(seq 1 30); do
  sleep 2
  if systemctl --user is-active --quiet "$SERVICE" \
     && "$ORCA_DIR/bin/orca-ide" --version 2>/dev/null | grep -q "$NEW" \
     && "$ORCA_DIR/bin/orca-ide" bot list --json >/dev/null 2>&1 \
     && "$ORCA_DIR/bin/orca-ide" automations list --json >/dev/null 2>&1; then
    OK=1
    break
  fi
done

if [ "$OK" = 1 ]; then
  as_root rm -rf "$BACKUP"
  log "OK $NEW"
  exit 0
fi

log "verify failed after updating to $NEW, rolling back to $CUR"
rollback
exit 1
