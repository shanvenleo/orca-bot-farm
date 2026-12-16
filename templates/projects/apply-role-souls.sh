#!/usr/bin/env bash
# Apply role templates to bot SOULs (generic <role>-<project> scheme).
# A bot named exactly like a _roles/<name>.md file is a shared/template bot.
# A bot named <role>-<project> gets a project header and same-project bot names.
set -u

PROJECTS_DIR=${PROJECTS_DIR:-$(cd "$(dirname "$0")" && pwd)}
ORCA_IDE=${ORCA_IDE:-$HOME/.local/orca-server/bin/orca-ide}
ROOT=${PROJECTS_ROOT:-$PROJECTS_DIR}
ROLE_DIR="$PROJECTS_DIR/_roles"
changed=0
roles=$(find "$ROLE_DIR" -maxdepth 1 -type f -name '*.md' -printf '%f\n' 2>/dev/null | sed 's/\.md$//')

for d in "$HOME"/.orca/bots/*; do
  [ -f "$d/bot.json" ] || continue
  name=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1], encoding="utf-8"))["name"])' "$d/bot.json" 2>/dev/null) || continue

  if [ -f "$ROLE_DIR/$name.md" ]; then
    PROJECTS_DIR="$PROJECTS_DIR" ORCA_IDE="$ORCA_IDE" python3 - "$ROLE_DIR/$name.md" "$d/SOUL.md" <<'PY'
import os, sys
src, out = sys.argv[1], sys.argv[2]
s = open(src, encoding="utf-8").read()
s = s.replace("__PROJECTS_DIR__", os.environ["PROJECTS_DIR"])
s = s.replace("__ORCA_IDE__", os.environ["ORCA_IDE"])
open(out, "w", encoding="utf-8", newline="\n").write(s)
PY
    echo "SOUL updated: $name -> $d"
    changed=1
    continue
  fi

  if [[ "$name" == *-* ]]; then
    role="${name%%-*}"
    project="${name#*-}"
    if [ "$role" != "小助理" ] && [ -f "$ROLE_DIR/$role.md" ] && [ -d "$ROOT/$project" ]; then
      PROJECTS_DIR="$PROJECTS_DIR" ORCA_IDE="$ORCA_IDE" python3 - \
        "$ROLE_DIR/$role.md" "$d/SOUL.md" "$name" "$role" "$project" "$ROOT/$project" "$roles" <<'PY'
import os, sys

base, out, name, role, project, project_path, roles_raw = sys.argv[1:8]
s = open(base, encoding="utf-8").read()
s = s.replace("__PROJECTS_DIR__", os.environ["PROJECTS_DIR"])
s = s.replace("__ORCA_IDE__", os.environ["ORCA_IDE"])

header = (
    f"**项目：{project}（{project_path}）**。你是这个项目的专属 bot："
    "只读写本项目；项目事实写本项目 `memory/`；不要读/改其他项目。"
    "你的 Home chat 就是这个项目的工作 chat。"
)
lines = s.splitlines()
if lines and lines[0].startswith("# "):
    lines[0] = f"# {name}"
    lines[1:1] = ["", header, ""]
    s = "\n".join(lines) + "\n"
else:
    s = f"# {name}\n\n{header}\n\n{s}"

s = s.replace(f"你是「{role}」", f"你是「{name}」", 1)
for r in roles_raw.splitlines():
    r = r.strip()
    if not r or r == "小助理":
        continue
    s = s.replace(f"bot:{r}", f"bot:{r}-{project}")

open(out, "w", encoding="utf-8", newline="\n").write(s)
PY
      echo "SOUL generated: $name -> $d"
      changed=1
    fi
  fi
done

if [ "$changed" = "0" ]; then
  echo "no role bots found (create bots first)"
fi