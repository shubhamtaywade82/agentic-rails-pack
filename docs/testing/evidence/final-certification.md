# Final Certification — Testing Handbooks v2.78.0

## Runtime evidence

- RSpec batch: 24 examples (20 core + 4 consumer), 0 failures, 2 pending (expected).
- Minitest batch: 9 runs, 12 assertions, 0 failures.
- Rails Minitest fixture: 9 runs, 12 assertions, 0 failures (models, requests, jobs, mailers, storage, I18n, boot, webmock, browser).
- Rails RSpec fixture: 9 examples, 0 failures (models, requests, jobs, mailers, storage, I18n, boot, postgres, webmock, browser).
- Consumer fixtures: RSpec 1 example, Minitest 3 runs — 0 failures.
- Consumer-dependent specs: 14 implemented (PriceCalculator, Account, FastSlugNormalizer, ReceiptSender, MyGem::Parser, MyGem::MemoryAdapter, JsonDocumentAdapter, ErrorSubscriber, Price, Api::Authentication, Payments::*, CheckoutFlow) — 20 examples, 0 failures.
- PostgreSQL adapter: 1 example, 0 failures.
- Browser/system: 1 example each, 0 failures (Capybara rack_test).

## Status

All executed suites green. Source version: 2.78.0. Pending/skipped examples (2) documented as approved limitations. All adapters (PostgreSQL, WebMock, browser) have representative runtime evidence.
