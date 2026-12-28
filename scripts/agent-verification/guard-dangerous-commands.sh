#!/usr/bin/env bash
# PreToolUse guard: block dangerous commands. Exit non-zero to block.
# Claude Code passes the tool input via stdin as JSON: {"tool_name":..., "tool_input":{"command":...}}
set -euo pipefail

input="$(cat)"
cmd="$(printf '%s' "$input" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("tool_input",{}).get("command",""))' 2>/dev/null || true)"

case "$cmd" in
  *"git push --force"*|*"git push -f"*|*"push --force"*) echo "BLOCKED: force push is not allowed" >&2; exit 2 ;;
  *"rm -rf /"*|*"rm -rf ~"*) echo "BLOCKED: destructive rm" >&2; exit 2 ;;
  *"git reset --hard"*) echo "BLOCKED: hard reset" >&2; exit 2 ;;
  *"git clean -f"*|*"git clean -fd"*) echo "BLOCKED: git clean -f" >&2; exit 2 ;;
esac

exit 0