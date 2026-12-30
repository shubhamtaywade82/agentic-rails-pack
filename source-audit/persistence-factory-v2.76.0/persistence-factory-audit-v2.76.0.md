# RSpec persistence/factory lane audit — v2.76.0

Date: 2026-12-27  
Canonical source: `RSPEC.md` v2.76.0  
Runtime: Ruby 3.3.8; RSpec 3.13, Rails/Active Record and database gems unavailable in this environment.

## Scope

Reviewed all **72** persistence/factory-routed Ruby fences in the current 161-fence RSpec handbook. Fence identities were assigned using the v2.68.0 primary-lane map, then each selected fence was re-extracted from the current v2.76.0 handbook and given a fresh source line range and SHA-256 digest. The accompanying JSON manifest records exact code for every selected fence.

Current mutually exclusive lane counts remain:

| Primary lane | Fences |
|---|---:|
| RSpec Core / Ruby-only | 33 |
| Rails / Active Support / I18n | 38 |
| Persistence / factory | 72 |
| Browser / system | 8 |
| External tooling / Appraisal | 6 |
| Process / filesystem / CLI | 4 |
| **Total** | **161** |

## Corrections in this iteration

| Fence | Issue | Correction |
|---:|---|---|
| 20 | Example described an enqueue event while `perform_enqueued_jobs` actually drains and performs the job. | Renamed it to describe the tested execution behavior; enqueue-only assertions remain a separate contract. |
| 22 | Minimal `insert_all!` rows could fail unrelated NOT NULL constraints before reaching the unique index. | Seed a valid FactoryBot record and derive a duplicate row from its persisted attributes, omitting the primary key. |
| 55 | The request test attempted to change `owner_id` but asserted only the `archived` field. It also lacked an explicit authenticated actor. | Sign in as the original owner and assert owner identity remains unchanged alongside the non-privileged update. |
| 69 | Non-block `travel` relied on teardown cleanup that should not be assumed for a plain RSpec group. | Use block-scoped time travel; clarify the `after_teardown` versus RSpec lifecycle boundary. |
| 78 | Failure injection occurred before a transfer row was written and the test only asserted outbox count. | Fail outbox persistence, assert the exception, and assert both transfer and outbox counts are unchanged. This gives a stronger rollback contract, while real adapter execution remains required. |
| 92, 93, 96 | JSON request examples used `JSON.parse` without explicit library loading. | Add `require "json"` to each fence. |
| 105 | Product/cache cleanup could skip cache deletion if database cleanup raised, and lazy `let` could allocate the record from teardown. | Use `let!`; delete the database record and delete the cache key in `ensure`. |
| 134 | Assigning `Current.tenant` and calling `Current.reset` discarded any prior tenant context. | Use `Current.set` block scoping and assert the prior tenant value is restored. |
| 136 | Test name claimed a failed update, while the update assigned the same secret value and could be a no-op. | Use distinct old/new sentinel values, assert the new encrypted value persisted, and assert neither old nor new plaintext appears in logs. |
| 137 | The test stubbed `encrypted_payload`, an implementation seam not guaranteed by Active Record Encryption, then called `reload`. | Corrupt the persisted ciphertext through quoted adapter SQL, reload, and assert the public encrypted attribute read raises the expected decryption error. |

## Shared guidance strengthened

**Active Storage file cleanup:** the Rails Active Storage testing guide notes that integration/system-test uploaded files are not necessarily removed when database transactions roll back. The handbook now calls for a suite-level RSpec cleanup of a test-owned Disk-service root and a distinct root per parallel worker. It explicitly warns against deleting shared roots from individual examples. This applies to attachment examples across sections 26, 50 and 51.

**Disposable migrations:** `with_disposable_migration_database` remains an application-owned helper, not a Rails API. The text now requires a helper-level failure-path spec proving that a failed migration restores the original connection and removes the disposable database/schema.

**Allocation thresholds:** the 25,000-allocation threshold in the illustrative example is labelled as a project-owned baseline, not a portable Ruby/Rails constant. The handbook recommends warmup, keeping fixture construction outside the measured path, and calibration for the supported runtime matrix.

## Fence inventory

The exact 72 fences are:

`6, 18, 20, 22, 23, 26, 27, 28, 29, 30, 33, 34, 35, 37, 38, 40, 41, 42, 52, 53, 54, 55, 56, 66, 69, 73, 75, 78, 79, 81, 82, 84, 86, 88, 92, 93, 94, 96, 98, 99, 100, 101, 102, 103, 105, 106, 107, 109, 111, 112, 113, 114, 115, 116, 117, 118, 119, 126, 129, 130, 133, 134, 135, 136, 137, 141, 142, 143, 144, 145, 146, 161`

Use `persistence-factory-manifest-v2.76.0.json` for complete source text, headings, source locations, required libraries, and SHA-256 hashes. The `fences/` directory holds one exact Ruby source file per selected fence.

## Validation and limits

- RSpec Ruby fences: 161/161 passed `ruby -c` under Ruby 3.3.8.
- Minitest Ruby fences: 148/148 passed `ruby -c` under Ruby 3.3.8.
- Persistence/factory fences re-extracted: 72/72; manifest SHA-256 values match current source.
- Changed fences individually syntax-checked; zero Ruby syntax errors.
- Primary-lane counts reconcile to 161.
- RSpec runtime remains 0/161: the six pinned RSpec gems are unavailable and package-source DNS fails.
- No Active Record, FactoryBot, migration, transaction, callback, encryption, Active Storage, database, or adapter runtime pass is claimed. No consuming Rails application or database configuration was supplied.

The Rails documentation references used for the corrections are linked in `RSPEC.md` §§42, 50, 54, 56, 68 and 72. The most relevant Rails 8.1 references are the [Active Record transaction callback API](https://api.rubyonrails.org/v8.1/classes/ActiveRecord/Transactions/ClassMethods.html), [Active Storage testing guide](https://guides.rubyonrails.org/v8.1/active_storage_overview.html#testing), [ActiveSupport::Testing::TimeHelpers](https://api.rubyonrails.org/v8.1.1/classes/ActiveSupport/Testing/TimeHelpers.html), and [Active Record Encryption API](https://api.rubyonrails.org/v8.1/classes/ActiveRecord/Encryption/Encryptor.html). Select references matching the consuming application's actual Rails release.
