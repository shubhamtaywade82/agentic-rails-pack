# Isolated RSpec Core handbook runtime

This fixture executes a deliberately small, dependency-isolated subset of the standalone RSpec handbook.

## Provenance

The ten copied Ruby fences/fragments are exact snapshots from `RSPEC.md` **v2.77.0**:

| Ruby fence ordinal | Fixture | Source lines | Expected examples |
|---:|---|---:|---:|
| 7 | `source-fragments/fence_007.rb` | 208–209 | 1 wrapped exception matcher |
| 8 | `source-fragments/fence_008.rb` | 227–228 | 1 wrapped numeric matcher example |
| 9 | `source-fragments/fence_009.rb` | 234–238 | 1 wrapped composed matcher example |
| 10 | `spec/support/fence_010_matcher.rb` | 245–253 | matcher definition |
| 12 | `source-fragments/fence_012.rb` | 341–348 | one wrapped Mocks example |
| 77 | `spec/fence_077_spec.rb` | 2984–3015 | 1 |
| 83 | `spec/fence_083_spec.rb` | 3412–3429 | 1 |
| 150 | `spec/fence_150_rake_spec.rb` | 6257–6283 | 1 |
| 156 | `spec/support/fence_156.rb` | 6720–6727 | helper |
| 157 | `spec/fence_157_spec.rb` | 6733–6749 | 3 |
| **Total** | | | **12** |

`source-manifest.json` stores the source version, fence ordinals, source line ranges and SHA-256 checksums. The CI job verifies those hashes before running RSpec.

## Runtime contract

- Ruby matrix: 3.2, 3.3, 3.4.
- RSpec meta-gem: 3.13.2.
- RSpec Core: 3.13.7.
- RSpec Expectations: 3.13.6.
- RSpec Mocks: 3.13.9.
- RSpec Support: 3.13.8.
- diff-lcs: 1.6.2.
- Rake: 13.2.1.
- Expected result: 12 examples, 0 failures, 0 pending, 0 errors outside examples.

The job uses an isolated Gemfile and lockfile. It does not change the repository's root dependencies.

## Scope boundary

This batch covers standalone RSpec Core/Mocks/Expectations behavior: a typed exception matcher, numeric tolerance/range matchers, nested matcher composition, a policy custom matcher, fallback and argument-specific stubs, yielded values, interaction constraints, thread coordination, exception-safe environment restoration, the Discount domain-object example, and Rake task argument handling with global application restoration. Fence 12 is wrapped in an RSpec example to provide local doubles and values; the source fragment itself remains byte-for-byte identical to the handbook. It does **not** certify Rails, Active Record, factories, browser/system tests, external adapters, or the remaining consumer-dependent Core specs.

No production domain class has been invented: the `Discount` class is part of the exact handbook source fence 156 and is paired with its source fence 157 examples.

## Reproduction

From this directory, with the pinned bundle installed. The wrapper calls the public `RSpec::Core::Runner.run(args)` API so RSpec formatter options do not remain in process `ARGV`; the Rake example calls `Rake.application.init` in the same process.

```sh
ruby scripts/verify_source_manifest.rb
BUNDLE_GEMFILE="$PWD/Gemfile" bundle exec ruby scripts/run_rspec.rb
ruby scripts/verify_rspec_results.rb tmp/rspec-core-results.json
```

A syntax pass or a source hash match is not a runtime pass. The CI result is the runtime evidence.
