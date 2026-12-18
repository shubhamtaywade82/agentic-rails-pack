---
status: accepted
---

# Consolidate Overlapping Skills and Adopt Ruby 3.4+/Rails 8.0+ Defaults

We are retiring redundant intra-pack skill identifiers into `retired_skills` (`rails-security-engineering`, `rails-cross-boundary-authorization-security`, `rails-staff-principal-architecture`, and four `stack-minimality-*` sub-skills) and relocating the nine deprecated React/TypeScript skills into `relocated_skills` (pointing to `react-agent-skills`), while preserving every Rails/review identifier currently referenced by `agentic-sdlc-kit` (`rails-authorization`, `rails-architecture`, `change-review`, `ai-code-review`, `stack-minimality`, `stack-minimality-review`) with non-overlapping boundaries. At the same time, active skill guidance adopts Ruby 3.4+/4.0-ready and Rails 8.0/8.1 conventions as primary defaults while retaining explicit Ruby 3.2+ and Rails 7.1+ fallback branches.

## Considered Options

- **Keep all 115 skills active and rely on routing prose alone**: Rejected because overlapping security, authorization, architecture, and review skills inflate context consumption and cause routing ambiguity (`rails-authorization` vs `rails-cross-boundary-authorization-security`).
- **Delete or rename `agentic-sdlc-kit`-referenced IDs immediately**: Rejected because downstream SDLC stage mappings break unless coordinated across repositories; folding non-referenced siblings into `references/` and preserving kit-referenced IDs achieves consolidation safely without breaking consumers.
- **Target Rails 8.1 / Ruby 4.0 exclusively**: Rejected because production Rails applications in the ecosystem still run Ruby 3.2–3.4 and Rails 7.1–8.0; default recommendations must favor modern primitives while preserving version-gated fallbacks.

## Consequences

- Downstream packs and `agentic-sdlc-kit` retain intact skill resolution for active Rails, review, and minimality IDs, while retired IDs resolve cleanly to replacements via `retired_skills`.
- All new and updated Domain Skills must separate modern default recommendations from version-gated fallback branches verified against official release notes.
