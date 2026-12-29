# RSpec and Minitest Handbook Completion

## Objective

Complete runtime verification and integration certification of the consolidated Ruby/Rails RSpec and Minitest handbooks.

Canonical documents:
- docs/testing/README.md
- docs/testing/RSPEC.md
- docs/testing/MINITEST.md

## Non-negotiable rules

1. Inspect the repository, lockfiles, existing workflows and test conventions before changing anything.
2. Preserve the existing root test stack. RSpec and Minitest 6 compatibility fixtures must remain isolated.
3. Never add Minitest 6 or minitest-mock to the root production or default test bundle.
4. Never claim runtime execution from syntax checks, source inspection or assertion-presence checks.
5. Every handbook code fence must have an explicit verification disposition.
6. Preserve exact source provenance for copied examples using SHA-256.
7. Never invent consumer production classes to make handbook examples pass.
8. Consumer-dependent examples require an explicitly named fixture or real consumer application.
9. Use TDD for behavior changes: RED, GREEN, REFACTOR.
10. Never use arbitrary sleeps, uncontrolled network access, production credentials or production databases.
11. Preserve framework boundaries: RSpec syntax remains in RSpec examples; Minitest syntax remains in Minitest examples.
12. Report every skipped, pending, blocked and unsupported test explicitly.
13. Preserve the root Gemfile and Gemfile.lock unless a separately approved change proves they must change.
14. Never merge, release or push directly to main without explicit human approval.

## Required verification evidence

For every task report:
- Files changed.
- Why each file changed.
- Test commands executed.
- Ruby, Rails, RSpec, Minitest and adapter versions.
- RED result.
- GREEN result.
- Full validation result.
- Pending/unsupported items.
- Source hashes and provenance when handbook examples were extracted.

## Runtime status vocabulary

- NOT_CHECKED
- SYNTAX_PASS
- SOURCE_REVIEWED
- STATIC_VALIDATED
- RUNTIME_PASS
- INTEGRATION_PASS
- NOT_RUN
- BLOCKED
- NOT_APPLICABLE

Never convert NOT_RUN or BLOCKED into PASS.
