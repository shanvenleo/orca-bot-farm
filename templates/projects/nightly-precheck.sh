#!/usr/bin/env bash
# Exit 0 if any project has an unchecked "- [ ]" task; non-zero otherwise.
ROOT=$(cd "$(dirname "$0")" && pwd)
grep -rq '^- \[ \] ' "$ROOT"/*/tasks/inbox.md 2>/dev/null