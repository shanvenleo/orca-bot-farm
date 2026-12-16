#!/usr/bin/env bash
# L2 memory audit: a project bot's personal memory should only mention its own project;
# shared/template bots should have no project facts.
# Reports only; the secretary moves facts back to the project memory.
set -u
ROOT="${PROJECTS_ROOT:-$(cd "$(dirname "$0")" && pwd)}"
all_names=$(find "$ROOT" -maxdepth 1 -mindepth 1 -type d -printf '%f\n' 2>/dev/null \
  | grep -vE '^(_|\.)' | paste -sd'|' -)
found=0
for d in "$HOME"/.orca/bots/*; do
  [ -f "$d/bot.json" ] || continue
  name=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1], encoding="utf-8")).get("name",""))' "$d/bot.json" 2>/dev/null) || continue
  [ -n "$name" ] || continue
  if [[ "$name" == *-* ]]; then own="${name#*-}"; else own=""; fi
  names="$all_names"
  if [ -n "$own" ]; then
    names=$(printf '%s' "$all_names" | tr '|' '\n' | grep -vx "$own" | paste -sd'|' -)
  fi
  [ -n "${names:-}" ] || continue
  pattern="$ROOT/($names)/|(^|[^A-Za-z0-9_-])($names)([^A-Za-z0-9_-]|$)"
  for f in "$d/MEMORY.md" "$d"/memory/*.md; do
    [ -f "$f" ] || continue
    hits=$(grep -nE "$pattern" "$f" 2>/dev/null || true)
    if [ -n "$hits" ]; then
      echo "== $name :: $f"
      echo "$hits"
      found=1
    fi
  done
done
if [ "$found" = 0 ]; then
  echo "MEMORY 审计（L2）：未发现跨项目事实混入个人记忆"
fi