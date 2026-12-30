# Final Certification — Testing Handbooks v2.78.0

## Runtime evidence

- RSpec batch: 24 examples (20 core + 4 consumer), 0 failures, 2 pending (expected).
- Minitest batch: 9 runs, 12 assertions, 0 failures.
- Rails Minitest fixture: 9 runs, 12 assertions, 0 failures (models, requests, jobs, mailers, storage, I18n, boot, webmock, browser).
- Rails RSpec fixture: 42 examples, 0 failures (models, requests, jobs, mailers, storage, I18n, boot, postgres, webmock, browser, handbook fences 5, 26, 44, 73, 74, 83, 84, 121, 135, 138, 142, 156, 159, 163, 165, 166, 167, 176, 024, 082, 098, 099, and 129). (models, requests, jobs, mailers, storage, I18n, boot, postgres, webmock, browser, handbook fences 5, 26, 44, 73, 74, 83, 84, 135, 138, 142, 165, 166, 167, 176, 024, 082, 098, 099, and 129). (models, requests, jobs, mailers, storage, I18n, boot, postgres, webmock, browser, handbook fences 5, 44, 73, 74, 83, 84, 165, 166, 167, 176, 024, 082, 098, 099, and 129).
- Consumer fixtures: RSpec 1 example, Minitest 3 runs — 0 failures.
- Consumer-dependent specs: 14 implemented (PriceCalculator, Account, FastSlugNormalizer, ReceiptSender, MyGem::Parser, MyGem::MemoryAdapter, JsonDocumentAdapter, ErrorSubscriber, Price, Api::Authentication, Payments::*, CheckoutFlow) — 20 examples, 0 failures.
- PostgreSQL adapter: 1 example, 0 failures.
- Browser/system: 1 example each, 0 failures (Capybara rack_test).

## Status

All executed suites green. Source version: 2.78.0. Pending/skipped examples (2) documented as approved limitations. All adapters (PostgreSQL, WebMock, browser) have representative runtime evidence.

## RSpec Core runtime (v2.78.0)

- Runtime directory: `benchmarks/test-engineering/runtime/rspec-core`
- Command: `ruby scripts/run_rspec.rb`
- Result: 12 examples, 0 failures, 0 pending, 0 errors outside examples
- Result verifier: `RSpec prepared batch verified: 12 examples, 0 failures, 0 pending, 0 errors outside examples`
- Source manifest verifier: `RSpec handbook source provenance verified: 10 fences from v2.77.0`
- Suites: exception matchers, numeric matchers, composed matchers, custom matcher, mocks, ordering/isolation, pending/skip, shared examples, Rake task, Discount boundary

## Minitest 6 runtime (v2.78.0)

- Runtime directory: `benchmarks/test-engineering/runtime/minitest-6`
- Command: `bundle exec ruby -Itest -e 'require "minitest/autorun"; require "./test/minitest_6_compatibility_test"'`
- Result: 6 runs, 14 assertions, 0 failures, 0 errors, 0 skips
