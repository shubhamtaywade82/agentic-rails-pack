# RSpec Core runtime audit — v2.78.0

## Scope

Executed five exact Ruby examples extracted from the standalone `RSPEC.md` v2.77.0 source. The batch uses source fences 77, 83, 156 and 157; fence 156 defines the helper class used by fence 157.

| Fence | Source lines | Expected examples | Subject |
|---:|---:|---:|---|
| 77 | 2984–3015 | 1 | Bounded thread coordination and worker exception propagation |
| 83 | 3412–3429 | 1 | Exception-safe process environment restoration |
| 156 | 6720–6727 | helper | Discount value-object implementation |
| 157 | 6733–6749 | 3 | Discount rounding, boundary values and invalid inputs |

`source-manifest.json` records exact source hashes and source line ranges. `scripts/verify_source_manifest.rb` verifies all four copied source fences before RSpec execution.

## Pinned runtime

- Ruby: 3.2, 3.3, 3.4
- RSpec meta-gem: 3.13.2
- RSpec Core: 3.13.7
- RSpec Expectations: 3.13.6
- RSpec Mocks: 3.13.9
- RSpec Support: 3.13.8
- diff-lcs: 1.6.2
- Bundler: 2.5.22

## CI evidence

Draft PR: https://github.com/shubhamtaywade82/agentic-rails-pack/pull/197

Workflow run: https://github.com/shubhamtaywade82/agentic-rails-pack/actions/runs/52561288846

All three dedicated RSpec Core jobs passed:

| Ruby | Examples | Failures | Pending | Errors outside examples | Result |
|---|---:|---:|---:|---:|---|
| 3.2 | 5 | 0 | 0 | 0 | PASS |
| 3.3 | 5 | 0 | 0 | 0 | PASS |
| 3.4 | 5 | 0 | 0 | 0 | PASS |

Aggregate across matrix legs: 15 example executions, 0 failures, 0 pending, 0 errors outside examples. Each leg verified the four source hashes before running RSpec.

The first workflow attempt exposed a Bundler version-output assertion error. After correcting it, the next attempt exposed a relative support-file load path error. Both were corrected; the latest commit's three runtime jobs passed. The remaining root repository and Rails fixture checks were still running when this audit snapshot was prepared. This report does not claim the entire PR is green or merged.

## Local checks

- All four extracted fences and both verifier scripts pass `ruby -c`.
- Source provenance verification passes.
- A deliberate mutation of fence 77 was rejected by the SHA-256 verifier.
- The isolated Gemfile/lockfile resolves the six exact package versions using Bundler 2.5.22.
- Local RSpec installation remains unavailable because this environment cannot resolve `rubygems.org`; GitHub Actions supplied the actual RSpec runtime evidence.

## Coverage boundary

This batch certifies only five of the 161 unique RSpec handbook examples. The remaining 156 fences are not certified by this runtime result. Rails/Active Support, Active Record/factory, browser/system, external tooling, process/CLI, and consumer-dependent Core examples still require their appropriate host applications, adapters or isolated runners. No Rails or browser runtime pass is implied.
