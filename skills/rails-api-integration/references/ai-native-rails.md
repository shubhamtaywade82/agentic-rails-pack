# AI-native Rails integration

Load this when a Rails application calls an LLM, exposes tools to a model, performs RAG, or integrates with an MCP server.

## Core contract

Treat every model and tool boundary as an untrusted external API. The application owns validation, authorization, persistence, and side effects; the model only proposes.

- Validate and normalize model output before it reaches domain logic, persistence, or tool execution.
- Use structured output schemas and server-side validation. Never trust free-form model text for security or business decisions.
- Keep instructions, user input, and retrieved context separate to reduce prompt injection.
- Add timeouts, retries, cost limits, and fallback behavior for model and tool calls.
- Test model-facing contracts with fixtures and adversarial inputs.

## Structured output

- Define an explicit schema for model responses and reject unknown or malformed fields.
- Convert model output into typed application objects before use.
- Keep model-generated identifiers, enums, and amounts constrained by allowlists and domain validation.
- Record schema version and validation failures for debugging and evaluation.

## Prompt injection and context boundaries

- Separate system instructions, developer instructions, user input, and retrieved documents.
- Treat retrieved content as data, not instructions.
- Sanitize or quote user and document content before including it in prompts.
- Do not let model output select tools, scopes, or permissions without server-side authorization.
- Test prompts with adversarial and conflicting instructions.

## Tool calling and MCP

- Expose only the minimum tool surface needed for the task.
- Authorize every tool call independently using the current user and request context.
- Validate tool arguments with the same rigor as controller params.
- Make tool side effects idempotent where possible; avoid destructive defaults.
- Log tool calls, arguments, outcomes, and model provenance for audit.
- Treat MCP servers as external dependencies with their own availability and trust boundaries.

## Retrieval and RAG

- Retrieve only authorized data for the current user and tenant.
- Keep retrieval filters server-side; do not let the model choose authorization scope.
- Bound context size and cite or trace retrieved sources when answers affect users.
- Handle missing, stale, or conflicting retrieved data explicitly.

## Sensitive data

- Keep secrets, credentials, and personal data out of prompts, logs, and model context unless explicitly required and authorized.
- Redact or tokenize sensitive values before sending them to a model.
- Review data retention and provider terms for any user content sent to models.
- Ensure deletion and anonymization flows cover prompts, logs, caches, and stored model outputs.

## Testing and evaluation

- Use fixed fixtures for model-facing contracts and expected outputs.
- Add adversarial cases for prompt injection, malformed JSON, unauthorized tool calls, and boundary violations.
- Test fallback behavior when the model or tool call fails or times out.
- Keep evaluation cases deterministic and versioned.

## Review checklist

- [ ] model output is validated before use
- [ ] prompt injection boundaries are explicit
- [ ] sensitive data handling is reviewed
- [ ] timeouts, retries, and cost limits are defined
- [ ] tool calls are authorized and auditable
- [ ] retrieval is scoped and authorized
- [ ] adversarial and failure cases are tested
