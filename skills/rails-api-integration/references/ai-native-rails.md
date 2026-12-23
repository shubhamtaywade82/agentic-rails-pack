# AI-native Rails integration


Treat LLM and tool-calling integrations as untrusted external systems with explicit contracts.

- Validate and normalize model output before domain logic, persistence, or tool execution.
- Use structured output schemas and server-side validation.
- Separate instructions, user input, and retrieved context to reduce prompt injection.
- Add timeouts, retries, cost limits, and fallback behavior.
- Test model-facing contracts with fixtures and adversarial inputs.

## Agent review checklist additions

- [ ] model output is validated before use
- [ ] prompt injection boundaries are explicit
- [ ] tool calls are authorized and auditable
