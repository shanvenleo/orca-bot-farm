#!/usr/bin/env bash
# Install MCP servers from config/mcp/servers.example.json.
# Tokens come from the environment and are never written to the repo.
# Usage: CNB_API_TOKEN=... TAVILY_API_KEY=... bash install-mcp.sh
set -euo pipefail
export PATH="$HOME/.local/bin:$HOME/.local/orca-server/bin:$PATH"

: "${CNB_API_TOKEN:?set CNB_API_TOKEN}"
: "${TAVILY_API_KEY:?set TAVILY_API_KEY}"
command -v claude >/dev/null || { echo "claude missing" >&2; exit 1; }

HERE=$(cd "$(dirname "$0")" && pwd)
CONFIG="$HERE/../config/mcp/servers.example.json"
[ -f "$CONFIG" ] || { echo "missing $CONFIG" >&2; exit 1; }

CNB_API_TOKEN="$CNB_API_TOKEN" TAVILY_API_KEY="$TAVILY_API_KEY" python3 - "$CONFIG" <<'PY'
import json, os, subprocess, sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
tokens = {
    "CNB_API_TOKEN": os.environ["CNB_API_TOKEN"],
    "TAVILY_API_KEY": os.environ["TAVILY_API_KEY"],
    "API_TOKEN": os.environ["CNB_API_TOKEN"],
}

def expand(s):
    for k, v in tokens.items():
        s = s.replace("${" + k + "}", v)
    return s

for name, spec in data["mcpServers"].items():
    raw = expand(json.dumps(spec, ensure_ascii=False))
    subprocess.run(["claude", "mcp", "remove", name, "-s", "user"],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.run(["claude", "mcp", "add-json", name, raw, "--scope", "user"], check=True)
    print("installed", name)

print("Figma needs a one-time OAuth: claude mcp login figma --no-browser")
PY