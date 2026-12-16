#!/usr/bin/env bash
# 用法: new-project.sh <项目名> [一句话目标]
set -euo pipefail
self=$(cd "$(dirname "$0")" && pwd)
root="${PROJECTS_ROOT:-${PROJECTS_DIR:-$self}}"
name="${1:-}"
goal="${2:-}"
if [ -z "$name" ]; then
  echo "用法: $0 <项目名> [一句话目标]" >&2
  exit 1
fi
case "$name" in
  _*|.*) echo "项目名不要以 _ 或 . 开头（夜班会跳过）" >&2; exit 1;;
  */*|*'|'*) echo "项目名不能包含 / 或 |" >&2; exit 1;;
esac
dest="$root/$name"
if [ -e "$dest" ]; then
  echo "项目已存在: $dest" >&2
  exit 1
fi
cp -r "$root/_template" "$dest"
python3 - "$dest/CLAUDE.md" "$name" "$goal" <<'PY'
import sys
p, name, goal = sys.argv[1], sys.argv[2], sys.argv[3]
s = open(p, encoding="utf-8").read()
s = s.replace("{{NAME}}", name, 1)
if goal:
    marker = "这是本项目的 bot 共享工作区与记忆区。"
    s = s.replace(marker, f"目标：{goal}\n\n{marker}", 1)
open(p, "w", encoding="utf-8").write(s)
PY
python3 - "$dest/STATUS.md" <<'PY'
import sys, datetime
p = sys.argv[1]
s = open(p, encoding="utf-8").read().replace("YYYY-MM-DD", datetime.date.today().isoformat())
open(p, "w", encoding="utf-8").write(s)
PY
python3 - "$root/PORTFOLIO.md" "$name" <<'PY'
import sys, datetime, os
p, name = sys.argv[1], sys.argv[2]
if os.path.exists(p):
    s = open(p, encoding="utf-8").read()
else:
    s = "# 项目总览\n\n| 项目 | 阶段 | 进行中 | 阻塞 | 下一步 | 更新 |\n|---|---|---|---|---|---|\n"
if not s.endswith("\n"):
    s += "\n"
s += f"| {name} | 立项 | — | — | 写第一条任务 | {datetime.date.today().isoformat()} |\n"
open(p, "w", encoding="utf-8").write(s)
PY
python3 - "$dest/bots.json" "$name" <<'PY'
import json, sys
p, name = sys.argv[1], sys.argv[2]
data = {"产品": f"产品-{name}", "研发": f"研发-{name}", "评审": f"评审-{name}"}
open(p, "w", encoding="utf-8").write(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
PY
echo "已创建: $dest"
cat <<EOF
下一步:
  1) 编辑 $dest/CLAUDE.md 补充目标/范围
  2) 往 $dest/tasks/inbox.md 加第一条任务（- [ ] 任务（优先级 P1，产出：…））
  3) 或直接跟小助理说：项目 $name，任务 …，验收 …
  4) 小助理会检查三个项目 bot，缺失会发创建卡片
EOF