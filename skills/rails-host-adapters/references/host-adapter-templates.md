# Host Adapter Templates

Thin adapter configurations for each host, all delegating to
`bin/rails-quality-gate`.

## Claude Code (.claude/settings.json)

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Edit|MultiEdit|Write",
        "hooks": [
          {
            "type": "command",
            "onFailure": "block",
            "command": "FILE=$(jq -r '.tool_input.file_path // empty'); [[ -n \"$FILE\" ]] && ./bin/agent-guard-pretool file \"$FILE\" || exit 0"
          }
        ]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "Edit|MultiEdit|Write",
        "hooks": [
          {
            "type": "command",
            "command": "FILE=$(jq -r '.tool_input.file_path // empty'); [[ -n \"$FILE\" ]] && ./bin/rails-quality-gate --mode=edit --files=\"$FILE\" || exit 0"
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "timeout": 120,
            "command": "PAYLOAD=$(cat); if [[ $(echo \"$PAYLOAD\" | jq -r '.stop_hook_active // false') == 'true' ]]; then exit 0; fi; ./bin/rails-quality-gate --mode=staged"
          }
        ]
      }
    ]
  }
}
```

## Cursor (.cursor/hooks.json)

```json
{
  "version": 1,
  "hooks": {
    "beforeShellExecution": [
      {
        "command": "CMD=$(jq -r '.command // empty'); ./bin/agent-guard-pretool shell \"$CMD\" && echo '{\"permission\":\"allow\"}' || { echo '{\"permission\":\"deny\",\"agent_message\":\"Blocked by quality gate.\"}'; exit 2; }",
        "failClosed": true
      }
    ],
    "afterFileEdit": [
      {
        "command": "FILE=$(jq -r '.file_path // empty'); [[ -n \"$FILE\" ]] && ./bin/rails-quality-gate --mode=edit --files=\"$FILE\" || exit 0"
      }
    ]
  }
}
```

## OpenCode (.opencode/plugins/rails-quality-gate.ts)

```typescript
import type { Plugin } from "@opencode-ai/plugin";

export const RailsQualityGatePlugin: Plugin = async ({ $ }) => {
  return {
    "tool.execute.after": async (input, output) => {
      if (!["write", "edit"].includes(input.tool)) return;
      const filePath = input?.args?.filePath as string | undefined;
      if (!filePath) return;
      const res = await $`./bin/rails-quality-gate --mode=edit --files=${filePath}`.nothrow();
      if (res.exitCode !== 0 && output?.output) {
        output.output += `\n\n[rails-quality-gate findings]\n${res.stderr.toString()}`;
      }
    },
  };
};
```

## Codex CLI (.codex/rules/quality-gate.rules)

```python
prefix_rule(
    pattern = ["./bin/rails-quality-gate"],
    decision = "allow",
    justification = "Always permit deterministic repository quality gate checks.",
)
```
