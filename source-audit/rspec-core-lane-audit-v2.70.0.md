# RSpec Core candidate audit — v2.70.0

## Scope and method

The v2.70 API-shaped classifier routes 33 of the 161 Ruby fences to the RSpec Core/Ruby-only lane. This audit extracts those exact source fences and runs `ruby -c` independently. It checks retained Core corrections and the fence 154 lane change. It does not load RSpec and makes no RSpec runtime claim.

| Fence | Subtype | Section | Standard-library requires | Syntax |
|---:|---|---|---|---|
| 1 | RSpec spec block | ### 3.1 Specify observable behavior | — | passed |
| 2 | RSpec spec block | ### 4.1 Example groups and examples | — | passed |
| 3 | RSpec configuration/DSL fragment | ### 4.3 Hooks | — | passed |
| 4 | RSpec configuration/DSL fragment | ### 4.6 Metadata-scoped hooks and helpers | — | passed |
| 7 | RSpec expectation fragment | ### 5.3 Exceptions | — | passed |
| 8 | RSpec expectation fragment | ### 5.6 Numeric tolerance and matcher composition | — | passed |
| 9 | RSpec expectation fragment | ### 5.6 Numeric tolerance and matcher composition | — | passed |
| 10 | Ruby helper/class or matcher fragment | ### 5.7 Custom matchers | — | passed |
| 11 | RSpec spec block | ### 6.2 Verifying doubles | — | passed |
| 12 | RSpec expectation fragment | ### 6.7 Configure responses and interaction constraints | timeout | passed |
| 13 | RSpec configuration/DSL fragment | ### 6.8 Verifying-double constant names | — | passed |
| 15 | RSpec configuration/DSL fragment | ### 13.1 Select examples with metadata and tags | — | passed |
| 16 | RSpec configuration/DSL fragment | ### 13.2 Rerun failures and mark unfinished examples honestly | — | passed |
| 17 | RSpec configuration/DSL fragment | ## 14. Suggested baseline configuration | — | passed |
| 44 | RSpec spec block | ### 28.1 Test through the public entry point | my_gem | passed |
| 46 | RSpec spec block | ### 28.3 Test supported extension points as contracts | — | passed |
| 49 | RSpec spec block | ### 31.1 Test the consumer-visible contract | — | passed |
| 72 | RSpec spec block | ### 37.4 Error reporting and exception policy | — | passed |
| 74 | RSpec spec block | ### 38.2 Assertion quality and meaningful failure messages | — | passed |
| 76 | RSpec expectation fragment | ### 38.5 Mutation testing and mutation-score interpretation | — | passed |
| 77 | RSpec spec block | ### 39.2 Coordinate threads deterministically | timeout | passed |
| 80 | Ruby helper/class or matcher fragment | ### 40.4 Test eventual consistency without arbitrary sleeps | — | passed |
| 83 | RSpec spec block | ### 42.3 Callback and exception-path cleanup | — | passed |
| 87 | RSpec configuration/DSL fragment | ### 42.9 Teardown after partial setup or failure | — | passed |
| 89 | RSpec spec block | ### 44.1 Build an authentication state-transition matrix | — | passed |
| 138 | RSpec spec block | ### 55.2. Test configuration behavior without depending on real secret material | — | passed |
| 139 | RSpec spec block | ### 55.3. Isolate `ENV` and credential selection | — | passed |
| 140 | RSpec spec block | ### 55.6. Prove secret redaction across observability and user-facing boundaries | — | passed |
| 155 | RSpec configuration/DSL fragment | ### 64.2. Random order and seed reproduction | — | passed |
| 156 | Ruby helper/class or matcher fragment | ### 65.2. Test behavior, not implementation spelling | — | passed |
| 157 | RSpec spec block | ### 65.2. Test behavior, not implementation spelling | — | passed |
| 159 | RSpec spec block | ### 67.1. Test both flag states and the default | — | passed |
| 160 | RSpec spec block | ### 69.2. Use shared examples for genuinely shared contracts | — | passed |

## Findings retained from v2.68/v2.69 and applied in v2.70.0

- Fence 12: the fallback `gateway.fetch` stub is now declared before the specific `with("item-42")` stub. RSpec Mocks checks the newest matching stub first; adding the specific stub last lets it override the fallback.
- Fence 72: the `have_received(:report)` matcher now uses keyword arguments for `handled:`, `severity:`, `context:`, and `source:`. This matches the Ruby 3 call signature instead of asserting a positional options hash.
- Fence 87: nested `ensure` guarantees `remove` is attempted even when `close` raises. The prose now states that an application-level cleanup-error collector is needed if both the primary example and cleanup can fail, so teardown errors do not mask the primary failure.
- Fence 77: the example now starts with `require "timeout"`; `workers.each(&:value)` runs after workers are released and results are collected. Calling `Thread#value` surfaces an exception raised in a worker instead of relying on stderr reporting or an eventual queue timeout.

- Fence 154: moved to the Process/filesystem/CLI lane because it now tests a child Ruby process and a core-only Bundler environment. The subprocess is intentionally consumer-configured through `CORE_ONLY_GEMFILE` and the actual optional adapter constant. This is a source/design correction, not a runtime pass.

## Candidate runtime readiness

- Fence 83 is a self-contained RSpec spec block at the source level, but still requires RSpec Core.
- Fence 77 requires `timeout` and RSpec Core; Queue and Thread are Ruby built-ins.
- Fence 157 requires RSpec Core plus the exact `Discount` helper from fence 156.
- Fence 154 is no longer a Core candidate; it is routed to Process/filesystem/CLI because it exercises Open3, a child interpreter and a dedicated Bundler environment.
- Other blocks include host classes, local gems, collaborators, values, configuration files, or test helpers that this handbook does not define. They remain consumer-dependent; no substitute domain code was fabricated.

## Verification result

- Core candidate syntax checks: **33/33 passed**.
- Full RSpec handbook Ruby syntax checks: **161/161 passed**.
- Source regression groups: **6/6 passed** (including the subprocess-based optional-adapter example shape).
- Plain-Ruby nested-cleanup probe: **passed**; this verifies Ruby `ensure` behavior only, not RSpec.
- Supplementary behavior probe: **7 runs, 14 assertions** under Ruby 3.3.8 / Minitest 5.20.0; 0 failures/errors/skips. It checks Ruby behavior from fences 77, 83, and 156/157 but is not RSpec execution and does not validate RSpec hooks or matchers.
- RSpec runtime execution from the current handbook: **0/161**. The attempted RSpec 3.13.2 installation failed because RubyGems DNS resolution is unavailable.

See the adjacent JSON manifest and `rspec-core-candidates-v2.70.0/` for exact extracted source and the supplementary Minitest probe.
