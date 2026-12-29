# Isolated RSpec Core handbook runtime

This fixture executes a deliberately small, dependency-free subset of the standalone RSpec handbook.

## Provenance

The four copied Ruby fences are exact snapshots from `RSPEC.md` **v2.77.0**:

| Ruby fence ordinal | Fixture | Source lines | Expected examples |
|---:|---|---:|---:|
| 77 | `spec/fence_077_spec.rb` | 2984–3015 | 1 |
| 83 | `spec/fence_083_spec.rb` | 3412–3429 | 1 |
| 156 | `spec/support/fence_156.rb` | 6720–6727 | helper |
| 157 | `spec/fence_157_spec.rb` | 6733–6749 | 3 |
| **Total** | | | **5** |

`source-manifest.json` stores the source version, fence ordinals, source line ranges and SHA-256 checksums. The CI job verifies those hashes before running RSpec.

## Runtime contract

- Ruby matrix: 3.2, 3.3, 3.4.
- RSpec meta-gem: 3.13.2.
- RSpec Core: 3.13.7.
- RSpec Expectations: 3.13.6.
- RSpec Mocks: 3.13.9.
- RSpec Support: 3.13.8.
- diff-lcs: 1.6.2.
- Expected result: 5 examples, 0 failures, 0 pending, 0 errors outside examples.

The job uses an isolated Gemfile and lockfile. It does not change the repository's root dependencies.

## Scope boundary

This batch covers only standalone Core/Ruby examples: thread coordination with bounded waits, exception-safe environment restoration, and a small domain-object example. It does **not** certify Rails, Active Record, factories, browser/system tests, external adapters, or the remaining consumer-dependent Core specs.

No production domain class has been invented: the `Discount` class is part of the exact handbook source fence 156 and is paired with its source fence 157 examples.

## Reproduction

From this directory, with the pinned bundle installed:

```sh
ruby scripts/verify_source_manifest.rb
BUNDLE_GEMFILE="$PWD/Gemfile" bundle exec rspec \
  --format progress \
  --format json --out tmp/rspec-core-results.json \
  --require spec/support/fence_156.rb \
  spec/fence_077_spec.rb spec/fence_083_spec.rb spec/fence_157_spec.rb
ruby scripts/verify_rspec_results.rb tmp/rspec-core-results.json
```

A syntax pass or a source hash match is not a runtime pass. The CI result is the runtime evidence.
