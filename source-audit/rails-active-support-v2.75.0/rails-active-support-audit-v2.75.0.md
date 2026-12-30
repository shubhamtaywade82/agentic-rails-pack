# Rails / Active Support lane follow-up audit — v2.75.0

**Review date:** 2026-12-27  
**Ruby runtime:** 3.3.8  
**Source:** canonical `RSPEC.md` v2.75.0  
**Scope:** 38 primary Rails / Active Support / I18n fences within the 161-fence RSpec handbook.  
**Evidence type:** source/dependency review, Ruby syntax validation, and standard-library probe; no Rails/RSpec runtime claim.

## Lane inventory

The 38 primary-lane fences are:

`5, 14, 19, 31, 32, 36, 39, 43, 47, 50, 51, 57, 65, 68, 70, 71, 85, 90, 91, 95, 104, 108, 110, 120, 121, 122, 123, 124, 125, 127, 128, 131, 132, 147, 149, 151, 152, 153`.

The full primary-lane totals reconcile to 161: 33 Core/Ruby-only, 38 Rails/Active Support/I18n, 72 persistence/factory, 8 browser/system, 6 external tooling/Appraisal, and 4 process/filesystem/CLI. Classification is an execution-routing aid, not proof that Rails is the only dependency.

## Findings and changes

| Fence | Issue | Correction |
|---:|---|---|
| 65 | Uses `JSON.parse` and `Hash#to_json` without explicitly loading JSON; relies on implicit Rails request-spec bootstrap. | Added `require "rails_helper"` and `require "json"`. |
| 95 | Uses `JSON.parse` without explicitly loading JSON; Rails request metadata requires Rails test setup. | Added `require "rails_helper"` and `require "json"`. |
| 110 | `create_and_upload!` writes bytes to Active Storage's service, but example only asserted `purge_later` enqueueing and left the uploaded test object behind. | Added `begin`/`ensure`, `blob.delete` for this object's storage bytes, and `blob.destroy!` for its metadata row. Cleanup attempts row destruction even if file deletion raises. The example requires an isolated local Disk test service and Active Job `:test` adapter. It deliberately does not call `purge` inside the open transaction; rollback alone does not remove uploaded bytes. |
| 149 | Uses Rails, `Open3.capture3`, `RbConfig.ruby`, and `JSON.parse` without explicit boot/standard-library dependencies. | Added `require "rails_helper"`, `require "json"`, `require "open3"`, and `require "rbconfig"`. |

A general rule was added to RSpec §68.3: Rails-dependent specs must load `rails_helper` directly or use an explicitly documented suite-wide bootstrap. `spec_helper` alone does not establish Rails/RSpec Rails metadata, routes, fixture helpers, or Active Support helpers.

The §68.15 historical audit contained a stale phrase stating that 37 Rails-lane fences were unexecuted. Fence 152 was later moved from persistence/factory to Rails in v2.66; the current count is 38. That historical execution-status sentence now states 38.

The direct-upload example in fence 108 now clarifies that `create_before_direct_upload!` only creates metadata and a signed blob reference. The file bytes are uploaded in a separate client/service phase. The DB rollback cannot remove bytes uploaded during that second phase; the relevant integration test owns cleanup.

## Verification

- All 161 RSpec Ruby fences pass `ruby -c` under Ruby 3.3.8.
- All 148 Minitest Ruby fences pass `ruby -c` under Ruby 3.3.8.
- The four modified Rails snippets (65, 95, 110, 149) were independently extracted and syntax-checked.
- `rails-stdlib-probe.rb` passes: explicit `json`, `open3`, `rbconfig` requires; `Open3.capture3` returns parsed JSON, empty stderr, and successful `Process::Status`.
- RSpec Core runtime remains 0/161. Rails, Active Support, Active Record, Active Storage, I18n, RSpec, and RSpec Rails are not installed. The pinned RSpec bundle cannot pass `bundle check` because six gems are unavailable and package-source DNS is failing.
- No Rails-lane RSpec example was runtime-executed in this environment.

## API references reviewed

- [Rails 8.1 Testing Guide — transactions](https://guides.rubyonrails.org/v8.1/testing.html): Rails tests use rollback transactions by default.
- [Rails 8.1 Active Storage Overview — testing](https://guides.rubyonrails.org/v8.1/active_storage_overview.html#testing): uploaded storage files are not automatically removed with DB rollback; test services and explicit cleanup are required.
- [ActiveStorage::Blob API](https://api.rubyonrails.org/v8.1/classes/ActiveStorage/Blob.html): `delete`, `purge`, and `purge_later` contracts; synchronous service deletion is not appropriate inside a transaction or callback.
- [Ruby 3.3 Open3 API](https://docs.ruby-lang.org/en/3.3/Open3.html): `capture3` argument-array invocation and stdout/stderr/status return values.
- [Ruby 3.3 standard library](https://docs.ruby-lang.org/en/3.3/standard_library_rdoc.html): standard-library modules are loaded with explicit `require`.

This report does not certify RSpec matchers, Rails runtime behavior, database/queue/storage adapters, or production services.
