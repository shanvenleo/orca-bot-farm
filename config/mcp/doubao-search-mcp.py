#!/usr/bin/env python3
"""Minimal MCP stdio server for Volcengine Doubao web search.

Env:
  DOUBAO_SEARCH_API_KEY   required, key from the Doubao search console
  DOUBAO_SEARCH_ENDPOINT  optional, defaults to the public endpoint

Only stdlib; no third-party packages. Speaks newline-delimited JSON-RPC on
stdio, so it works as a Claude Code / Orca bot MCP server.
"""

import json
import os
import sys
import urllib.error
import urllib.request

API_URL = os.environ.get(
    "DOUBAO_SEARCH_ENDPOINT", "https://open.feedcoopapi.com/search_api/web_search"
)
API_KEY = os.environ.get("DOUBAO_SEARCH_API_KEY", "")

TOOL = {
    "name": "web_search",
    "description": (
        "联网搜索（火山引擎豆包搜索）。需要最新信息、官方文档、版本/API 变更、"
        "公告或核对事实时使用；返回标题、链接和摘要。"
    ),
    "inputSchema": {
        "type": "object",
        "properties": {
            "query": {"type": "string", "description": "搜索词，尽量具体"},
            "count": {
                "type": "integer",
                "description": "返回条数 1-20，默认 5",
                "minimum": 1,
                "maximum": 20,
            },
        },
        "required": ["query"],
    },
}


def log(msg):
    print(msg, file=sys.stderr, flush=True)


def call_search(query, count):
    if not API_KEY:
        raise RuntimeError("DOUBAO_SEARCH_API_KEY not set")
    body = json.dumps(
        {"Query": query, "SearchType": "web", "Count": count}, ensure_ascii=False
    ).encode("utf-8")
    req = urllib.request.Request(
        API_URL,
        data=body,
        method="POST",
        headers={
            "Authorization": "Bearer " + API_KEY,
            "Content-Type": "application/json",
        },
    )
    with urllib.request.urlopen(req, timeout=25) as resp:
        data = json.load(resp)
    results = ((data or {}).get("Result") or {}).get("WebResults") or []
    lines = []
    for i, item in enumerate(results, 1):
        title = (item.get("Title") or "").strip()
        url = (item.get("Url") or "").strip()
        summary = (item.get("Summary") or item.get("Snippet") or "").strip()
        summary = " ".join(summary.split())
        if len(summary) > 800:
            summary = summary[:800] + "…"
        lines.append(f"{i}. {title}\n   {url}\n   {summary}")
    return "\n".join(lines) if lines else "没有搜索结果。"


def respond(msg_id, result=None, error=None):
    out = {"jsonrpc": "2.0", "id": msg_id}
    if error is not None:
        out["error"] = error
    else:
        out["result"] = result
    sys.stdout.write(json.dumps(out, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def text_result(text, is_error=False):
    return {"content": [{"type": "text", "text": text}], "isError": is_error}


def handle(req):
    method = req.get("method")
    msg_id = req.get("id")
    if msg_id is None:
        return  # notification (e.g. notifications/initialized)
    if method == "initialize":
        params = req.get("params") or {}
        protocol = params.get("protocolVersion") or "2024-11-05"
        respond(
            msg_id,
            {
                "protocolVersion": protocol,
                "capabilities": {"tools": {}},
                "serverInfo": {"name": "doubao-search", "version": "0.1.0"},
            },
        )
    elif method == "ping":
        respond(msg_id, {})
    elif method == "tools/list":
        respond(msg_id, {"tools": [TOOL]})
    elif method == "tools/call":
        params = req.get("params") or {}
        args = params.get("arguments") or {}
        if params.get("name") != "web_search":
            respond(msg_id, text_result(f"未知工具: {params.get('name')}", True))
            return
        query = str(args.get("query") or "").strip()
        if not query:
            respond(msg_id, text_result("缺少 query", True))
            return
        try:
            count = int(args.get("count") or 5)
        except (TypeError, ValueError):
            count = 5
        count = max(1, min(20, count))
        try:
            respond(msg_id, text_result(call_search(query, count)))
        except urllib.error.HTTPError as exc:
            detail = exc.read().decode("utf-8", "replace")[:300]
            respond(msg_id, text_result(f"搜索失败 HTTP {exc.code}: {detail}", True))
        except Exception as exc:  # network, timeout, bad JSON
            respond(msg_id, text_result(f"搜索失败: {exc}", True))
    else:
        respond(msg_id, None, {"code": -32601, "message": f"method not found: {method}"})


def main():
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            req = json.loads(line)
        except json.JSONDecodeError:
            log("skip non-JSON line")
            continue
        try:
            handle(req)
        except Exception as exc:  # never crash the loop
            log(f"handler error: {exc}")


if __name__ == "__main__":
    main()