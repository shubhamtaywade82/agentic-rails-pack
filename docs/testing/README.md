# Testing Documentation for `agentic-rails-pack`

**Current documentation release: 2.78.0** · Last reviewed: 2026-12-29

This directory contains the maintained, consolidated testing references for Ruby and Rails. The handbooks are deliberately framework-specific: use the RSpec guide for RSpec syntax and the Minitest guide for Minitest syntax. Do not introduce a second test framework into a repository merely because both references are available.

| Document | Purpose |
|---|---|
| [RSPEC.md](RSPEC.md) | RSpec Core, Expectations, Mocks, RSpec Rails, Rails integration types, reusable Ruby gems, engines, and the testing integrations covered in the index below. |
| [MINITEST.md](MINITEST.md) | Minitest assertions, lifecycle, mocks/stubs, Rails test cases, reusable contract modules, gems, engines, and the corresponding Rails testing integrations. |

## Current release — 2.78.0

This release adds the first actual RSpec runtime evidence from the current standalone handbook: five exact Core/Ruby examples (source fences 77, 83, 156 and 157) executed under RSpec 3.13.2 / Core 3.13.7 on Ruby 3.2, 3.3 and 3.4. SHA-256 provenance is verified before execution. Rails, persistence/factory, browser/system, external-tooling, and the remaining consumer-dependent examples remain unexecuted.

## 2.78.0 validation

- Executed five exact RSpec examples from RSPEC.md v2.77.0 on Ruby 3.2, 3.3 and 3.4: 15 aggregate example executions, zero failures, zero pending, zero errors outside examples.
- Source fences 77, 83, 156 and 157 were copied with source line ranges and SHA-256 checksums; the CI provenance gate passed on all three Ruby versions.
- RSpec versions were pinned to rspec 3.13.2, Core 3.13.7, Expectations 3.13.6, Mocks 3.13.9, Support 3.13.8 and diff-lcs 1.6.2.
- A deliberate local source mutation was rejected by the checksum verifier. The isolated Gemfile/lockfile metadata was parsed successfully with Bundler 2.5.22.
- The RSpec Core runtime job passed on all three Ruby versions in draft PR #197. Other root validation and Rails fixture jobs were still running at the time of this release; no full-PR-green claim is made.
- Current handbook RSpec runtime evidence is 5/161 unique examples. The other 156 fences are not certified by this runtime batch; Rails/database/factory/browser/adapter execution remains open.

## 2.77.0 validation

- Audited all eight browser/system RSpec fences: 58–64 and 158. The source manifest records source line ranges and SHA-256 checksums for each extracted fence.
- Corrected §34.5 to distinguish sequential named Capybara sessions (independent cookie/session contexts) from actual concurrent execution and documented the committed-state visibility requirement for browser app servers.
- Added explicit test-owned Active Storage Disk-service root cleanup guidance to the browser upload example, including worker-specific roots and the prohibition on deleting shared/default storage roots.
- Replaced the custom system-spec failure-screenshot `after` hook in fence 64 with centralized `Capybara.save_path` configuration; current RSpec Rails system-example integration invokes Rails' failure screenshot helper during teardown, so a second hook may duplicate captures.
- Browser documentation regression tests: 5/5 passed after the edits. RED baseline: 4/5 failed against the previous handbook text; GREEN: 5/5 passed.
- RSpec and Minitest Ruby fences: 161/161 and 148/148 passed `ruby -c`; all eight browser fences passed individual syntax checks. Classifier/source hashes, README links, section numbering, archive contents and byte-for-byte release comparisons passed.
- Runtime remains unverified: RSpec is 0/161, and Rails, RSpec Rails, Capybara, Selenium WebDriver, browser binaries, and a consuming Rails application are unavailable. No browser or Rails runtime pass is claimed.

## 2.76.0 validation

- Reviewed all 72 persistence/factory-routed Ruby fences using the v2.68.0 primary-lane map and current v2.76.0 source; current source hashes and extracted fence identities are recorded in the v2.76.0 audit package.
- Corrected the uniqueness-constraint seed to use a valid persisted factory row and clone its non-primary-key attributes for the duplicate insert.
- Strengthened the outbox rollback example so outbox persistence fails after the transfer path begins, the exception is asserted, and both transfer/event counts are verified unchanged.
- Scoped Rails time travel with a block, restored `Current` through `Current.set`, asserted strong-parameters ownership preservation, made product/cache cleanup exception-safe, and replaced an internal encrypted-payload stub with a quoted raw-database corruption step. The encrypted logging example now proves an actual secret change was persisted while neither old nor new plaintext appeared in logs.
- Added explicit `json` loads to three JSON request examples and clarified the shared Active Storage Disk-service cleanup policy, parallel-worker storage isolation, and disposable-migration helper failure-path contract.
- RSpec syntax sweep: 161/161 passed; Minitest syntax sweep: 148/148 passed; all modified Ruby snippets passed individual `ruby -c` checks.
- RSpec runtime remains 0/161: six pinned RSpec gems are unavailable, package-source DNS fails, and no consuming Rails application/database adapter was available. No database, callback, Active Storage, or adapter runtime pass is claimed.
- Archive contents, ZIP integrity, section numbering, README anchors, framework boundaries, and byte-for-byte release copies were checked.

## 2.75.0 validation

- RSpec and Minitest Ruby fences: 161/161 and 148/148 passed `ruby -c`; zero syntax errors. The four edited Rails snippets also passed individual syntax checks.
- Reviewed the full 38-fence Rails / Active Support / I18n lane and corrected missing `rails_helper` / standard-library loads in fences 65, 95, and 149, plus exception-safe Active Storage file cleanup in fence 110.
- The four modified snippets passed standalone Ruby syntax checks. Explicit `json`, `open3`, and `rbconfig` requires loaded successfully under Ruby 3.3.8; a small Open3 subprocess probe returned the expected stdout, stderr, and exit status.
- Corrected the historical 37-versus-38 Rails-lane execution count in the v2.65 audit text; current routing inventory remains 161 fences with lane counts 33/38/72/8/6/4.
- The pinned RSpec runner still stops at `bundle check`; RSpec and Rails gems are not installed and RubyGems DNS remains unavailable. No RSpec or Rails runtime execution is claimed; current RSpec runtime remains 0/161.
- README/handbook metadata, numbered sections, source links, ZIP contents, archive integrity, and byte-for-byte release copies were checked. The duplicate 2.74.0 Minitest changelog entry was removed.

## 2.74.0 validation

- RSpec and Minitest Ruby fences: 161/161 and 148/148 passed `ruby -c`; zero syntax errors.
- Reviewed all 14 consumer-dependent Core spec blocks and recorded each required class, public method, collaborator, and fixture in the machine-readable readiness matrix.
- Added explicit handbook notes for shared error-contract compatibility, adapter cleanup error masking, and real consumer loading of the slug normalizer.
- Rebuilt the standalone RSpec Core runner to extract source fences 77, 83, 156, and 157 from the package's own `RSPEC.md`; all four extracted files passed `ruby -c`.
- The runner is executable in the archive, passes `bash -n`, validates the pinned Gemfile/lockfile, and then stops at `bundle check` because six exact gems are missing. RSpec was not invoked; runtime remains 0/161.
- Source audit and handbook archives passed ZIP integrity checks; the handbook archive contains exactly the three canonical Markdown files and release copies match the working files byte-for-byte.

## 2.73.0 validation

- RSpec and Minitest Ruby fences: 161/161 and 148/148 passed `ruby -c`; zero syntax errors.
- The 15 reviewed Core fragments (8 configuration/DSL, 5 expectations, 2 helpers) individually passed syntax checks and were reviewed against RSpec 3.13 public Core, Expectations, Mocks, and hook references.
- `wait_until` RED/GREEN regression probe: original helper failed against the new contract (4 runs, 2 assertions, 2 failures, 2 errors); updated helper passed (4 runs, 12 assertions, 0 failures/errors/skips) under Ruby 3.3.8 / Minitest 5.20.0. This is not RSpec execution.
- The pinned RSpec runner and bundle were retried; `bundle check` reports the six exact gems missing and RubyGems/DNS access remains unavailable. RSpec runtime remains 0/161.
- Core readiness counts, the 161-fence classification, README links, numbered sections, archive contents, ZIP integrity, and byte-for-byte release copies were validated.

## 2.72.0 validation

- RSpec and Minitest Ruby fences: 161/161 and 148/148 passed `ruby -c`; zero syntax errors.
- The v2.70 classifier reproduced from a clean extraction: 161 total fences, lanes 33/38/72/8/6/4, Core subtype inventory 17/8/5/3, 12/12 classifier self-tests.
- RSpec Core Gemfile/lockfile parsed successfully with Bundler 2.5.22; the metadata verifier passed.
- Prepared runner preflight validated the lockfile and reached `bundle check`; all six pinned gems were reported missing and the runner correctly exited before RSpec.
- Result verifier accepted a synthetic 5-example/0-failure/0-pending report and rejected a report with one pending example. This tests the verifier, not RSpec.
- The Rake 13.2.1, Bundler environment, and Minitest 5.20.0 supplementary probes remain separate non-RSpec evidence.
- Direct RubyGems, Bundler index, GitHub/codeload network attempts failed DNS; no RSpec gem archive or installed RSpec code was found in searched local caches.
- README local links, Ruby fence counts, section numbering, release archive contents, ZIP integrity, and byte-for-byte release copies were validated.
- Current handbook RSpec runtime remains 0/161; Minitest 6.1.0 / `minitest-mock` 5.27.0 also remains blocked by package access.

## 2.71.0 validation

- RSpec and Minitest Ruby fences: 161/161 and 148/148 passed `ruby -c`; zero syntax errors.
- The isolated RSpec Core Gemfile and lockfile were parsed locally with Bundler 2.5.22. All six direct/resolved packages match the pinned versions and the source pack lockfile.
- The bundle metadata verifier passed; the result verifier accepted a synthetic 5-example/0-pending JSON report and rejected a report with one pending example.
- Prepared runner passes `bash -n`, resolves its default Gemfile, and uses the Bundler library fallback. Its `bundle check` reports the six missing packages and exits before RSpec execution.
- The host-owned `failing_transport` setup assumption is now documented in RSpec section 55.6.
- Both `gem install` and `bundle install` were retried and failed because RubyGems DNS/index access is unavailable. RSpec runtime remains 0/161; no test pass is claimed.
- ZIPs contain the expected three handbook files and the reproducibility/audit assets; archive integrity and byte comparisons passed.

## RSpec dependency and execution audit — 2.70.0

- Reclassified fence 154 from RSpec Core to Process/filesystem/CLI because it launches a child Ruby process under a dedicated Bundler environment. Updated the example to require `open3`/`rbconfig`, use a `CORE_ONLY_GEMFILE`, and assert the actual optional-adapter constant is absent in the child process.
- Final primary lanes are 33 RSpec Core/Ruby-only, 38 Rails/Active Support/I18n, 72 persistence/factory, 8 browser/system, 6 external tooling/Appraisal, and 4 process/filesystem/CLI; total 161.
- Reviewed the 33 remaining Core candidates: 17 spec blocks, 8 configuration/DSL fragments, 5 expectation fragments, and 3 helper/class/matcher fragments. All 33 passed individual `ruby -c` checks.
- Retained the fixes for fence 12 (fallback stub before argument-specific stub), fence 72 (Ruby 3 keyword-argument spy matching), fence 77 (timeout dependency and worker exception propagation), and fence 87 (nested `ensure` cleanup).
- The prepared three-spec runner checks the `rspec` meta-gem 3.13.2 plus RSpec Core 3.13.7, Expectations 3.13.6, Mocks 3.13.9, and Support 3.13.8 before execution. It resolves the consumer Gemfile before changing directories. Its shell syntax passes; it has not run because RSpec and the `bundle` executable are unavailable.
- The supplementary Minitest 5.20.0 behavior probe remains 7 runs, 14 assertions, 0 failures/errors/skips. It is not RSpec execution. The RSpec 3.13.2 installation attempt again failed because DNS cannot resolve `rubygems.org`; current-handbook RSpec runtime remains 0/161.

## 2.70.0 validation

- RSpec: 161/161 Ruby fences passed `ruby -c`; Minitest: 148/148 passed `ruby -c`; zero syntax errors.
- Classifier self-tests passed 12/12. Corrected primary execution lanes total 161: Core 33, Rails/Active Support 38, persistence/factory 72, browser/system 8, external tooling 6, and process/filesystem/CLI 4.
- RSpec Core candidates: 33/33 syntax passed; source regression groups 6/6 passed. The prepared RSpec runner passed `bash -n` and now rejects mismatched component versions.
- Process/filesystem/CLI lane: 4/4 syntax passed. The Bundler 2.5.22 `with_unbundled_env` + Open3 probe and Rake 13.2.1 probe passed as plain-Ruby checks, not as RSpec execution.
- Fence 154's child-process contract probe passed with Bundler 2.5.22 and Ruby's `Open3`/`RbConfig`; the actual consumer Gemfile and adapter constant remain project-owned inputs.
- RSpec runtime from the current handbook remains 0/161. The RSpec 3.13.2 install attempt failed because DNS cannot resolve `rubygems.org`; the Bundler 2.5.22 gem exists but the `bundle` executable is absent. No supplementary Minitest/Rake/plain-Ruby checks are counted as RSpec examples.
- README and handbook headers, numbered sections, local links, archive contents, ZIP integrity, and release-copy byte comparisons were checked.

## 2.69.0 validation

- RSpec: 161/161 Ruby fences passed `ruby -c`; Minitest: 148/148 passed `ruby -c`; zero syntax errors.
- RSpec Core candidate extraction and dependency classification were regenerated from the current handbook; all 34 Core candidates passed individual syntax checks.
- Five source regressions passed: the three v2.68 corrections plus fence 77 timeout loading and worker-exception propagation.
- Supplementary behavior probe: Ruby 3.3.8 / Minitest 5.20.0; 7 runs, 14 assertions, 0 failures, 0 errors, 0 skips. This is not RSpec execution and does not validate RSpec hooks or matchers.
- RSpec 3.13.2 installation was retried and failed because `rubygems.org` DNS resolution is unavailable; current-handbook RSpec runtime remains 0/161.
- README/handbook version metadata, section numbering, local links, three-file ZIP contents, archive integrity, and byte-for-byte release copies were checked.

## Final release review — 2.70.0

- README, RSPEC.md, and MINITEST.md headers agree on 2.70.0; all 309 Ruby fences passed syntax validation under Ruby 3.3.8.
- The primary execution classifier accounts for all 161 RSpec fences exactly once and passes 12/12 regression cases.
- The RSpec Core lane contains 33 fences and all 33 pass syntax checks. The Process/filesystem/CLI lane contains four fences and all four pass syntax checks.
- Open3/Bundler 2.5.22 and Rake 13.2.1 probes passed as plain-Ruby checks. They are not RSpec runtime results.
- The prepared RSpec runner verifies the meta-gem and component versions, resolves a relative Gemfile before changing directories, and fails closed on dependency mismatch. It has not run because the RSpec gems and `bundle` executable are unavailable in this environment.
- Current handbook RSpec execution remains 0/161. The three-file handbook ZIP contains exactly README.md, RSPEC.md, and MINITEST.md; integrity and byte-for-byte comparisons passed.

## 2.68.0 validation

- RSpec: 161/161 Ruby fences passed `ruby -c`; Minitest: 148/148 passed `ruby -c`; zero syntax errors.
- The 34 Core/Ruby-only candidate fences passed individual syntax checks and were extracted into the source-audit package with dependency classification.
- Three focused regression checks passed for the corrected stub order, keyword argument matcher shape, and nested cleanup guarantee; the Ruby cleanup probe confirmed `remove` runs after a raised `close`.
- RSpec 3.13 public APIs were checked against the versioned docs; this is source/API evidence, not RSpec runtime execution. Actual current-handbook RSpec runtime remains 0/161 due to RubyGems DNS failure.
- Canonical release metadata, section numbering, README local links, framework boundaries, three-file archive contents, ZIP integrity, and byte-for-byte release copies were checked.
- Minitest guidance and examples are unchanged; only shared release metadata was synchronized. Minitest 6.1.0 / `minitest-mock` 5.27.0 and consumer Rails adapter runtime remain pending.

## Final release review — 2.68.0

- README, RSPEC.md, and MINITEST.md release headers and change logs agree on 2.68.0.
- All 309 Ruby fences passed syntax validation under Ruby 3.3.8.
- The RSpec Core lane contains 34 fences; each was individually syntax-checked. RSpec runtime remains 0/161 and is not inferred from source review or plain-Ruby probes.
- The three-file handbook ZIP contains exactly README.md, RSPEC.md, and MINITEST.md. ZIP integrity and byte-for-byte release-copy comparisons passed.

## Browser/system, external dependency, and process/CLI audit — 2.67.0

- Corrected the classifier: RSpec matchers `be_within` and `a_value_within` were false-positive Browser/system matches because the regex matched the `within(` substring. Added two regression cases; classifier tests now pass 11/11.
- Browser/system: reviewed eight genuine examples (58–64, 158); replaced unsupported Capybara core matchers `have_role` and `have_label`, converted multi-user and upload fragments into complete system-spec structures, made buyer/admin/order and upload-user setup explicit, added `rails_helper` to the sign-in form example, and created the screenshot directory before capture.
- External dependencies: reviewed WebMock, SimpleCov, PropCheck, Appraisal, and GraphQL-Ruby examples; added missing `webmock/rspec`, `json`, `rails_helper`, and `graphql` requires and replaced invalid Appraisal placeholder strings with valid illustrative constraints.
- Process/filesystem/CLI: added missing `open3`, `rbconfig`, and `rake` requirements; documented that the clean-process gem test must point to a test-owned installed artifact. Fence 148 retains its v2.66 `stringio` require. The Rake task DSL/invocation sequence passed a separate plain-Ruby probe under Rake 13.2.1; the RSpec wrapper and Rails task loading remain unverified.
- The current 161-fence inventory routes to 34 Core, 38 Rails, 72 persistence/factory, 8 browser/system, 6 external-dependency/tooling, and 3 process/CLI examples. Every fence remains syntax-checked; the RSpec runtime count remains 0/161 due to RubyGems DNS failure.

## 2.67.0 validation

- RSpec: 161/161 Ruby fences passed `ruby -c`; Minitest: 148/148 passed `ruby -c`; zero Ruby syntax errors.
- Dependency classifier covers all 161 fences with counts 34/38/72/8/6/3 and passes 11/11 self-tests. The two numeric tolerance matcher examples are correctly Core candidates.
- Browser/system source review: eight fences (58–64, 158); external dependency/tooling review: six fences (21, 24, 25, 48, 67, 97); process/filesystem/CLI review: three fences (45, 148, 150).
- README section links, section numbering, framework separation, release metadata, archive contents, ZIP integrity, and byte-for-byte release copies were checked.
- RSpec runtime remains 0/161: no RSpec/Capybara/Rails/external testing gems are installed, and the attempted RSpec installation remains blocked by RubyGems DNS. No browser, application, or adapter runtime pass is claimed.

## Final release review — 2.67.0

- Current release metadata agrees across README, RSpec, and Minitest headers and both change logs.
- All 309 Ruby fences parse under Ruby 3.3.8 (161 RSpec, 148 Minitest); no syntax errors.
- The RSpec classifier routes 161 fences exactly once and passes 11 regression tests.
- The three-file archive contains exactly the README, RSPEC.md, and MINITEST.md; integrity and release-copy byte comparisons passed.
- Runtime status is explicit: RSpec current-handbook execution 0/161; Minitest 6.1.0 and `minitest-mock` 5.27.0 are not executed; downstream Rails, browser, database, queue, storage, and external adapter verification remains pending. The independent Rake 13.2.1 probe validates only the Rake DSL/task-argument API, not RSpec.

## Persistence / factory dependency audit — 2.66.0

- Reviewed all 73 fences in the previous persistence/factory candidate set. Fence 152 is now correctly routed to Rails / Active Support because it tests the already-initialized Rails application lifecycle; the final persistence/factory lane contains 72 fences.
- Corrected undefined project/account setup in fences 41 and 78. Fence 73 remains an intentional counter-example demonstrating a test smell, not recommended test code.
- Corrected fence 84's `have_received` spy setup and required a genuine outer commit before asserting `after_commit` publication. Fence 105 now uses the project's real-commit strategy, explicit product/cache cleanup, and a rollback check.
- Added explicit BigDecimal/JSON requirements to fence 94 and StringIO requirements to fences 107 and 136.
- Replaced migration execution against the current connection in fence 141 with an app-owned disposable-database helper that must restore the connection and destroy the temporary target in `ensure`.
- Corrected fence 152 to assert `Rails.application.initialized?` and `eager_load!`; a fresh boot/initializer check must run in a clean subprocess.
- Runtime remains blocked: no RSpec/Rails/Active Record gems are installed and RubyGems DNS cannot resolve `rubygems.org`. All changes are syntax-checked; no RSpec or database runtime success is claimed.

## Rails / Active Support dependency audit — 2.65.0

- Reclassified all 161 Ruby fences with API-shaped markers and 7/7 classifier regression cases. Corrected false positives for Appraisal (`fence 48`), GraphQL-Ruby (`fence 97`), and a literal "Rails Testing" input string (`fence 160`).
- Reviewed the 37 Rails / Active Support / I18n fences. Fixed missing `require` statements for JSON, StringIO, Base64, and Digest; made `ActiveSupport::Testing::TimeHelpers` inclusion explicit.
- Corrected the `after_commit` example to disclose that the default Rails transactional-test wrapper rolls back rather than proving an outer commit; the example requires a commit-capable isolated lane and explicit cleanup.
- Corrected the cache-expiration spy example: stub the method in each example because RSpec resets stubs, and use only a dedicated test cache store/namespace before clearing it.
- Replaced a raw production/test encryption-key matcher comparison with a digest/boolean comparison to prevent secret values appearing in RSpec failure diffs.
- Recorded the remaining host dependencies for storage, I18n, routes, credentials, queue adapters, and application-specific classes. The full 37-fence Rails lane remains unexecuted because Rails/Active Support/RSpec Rails are not installed.


## RSpec Core configuration and dependency review — 2.64.0

- Reviewed eight RSpec Core configuration/DSL fragments against RSpec 3.13 public hook, configuration, mocks, and ordering documentation; no unsupported public API call was found. Host resource placeholders remain illustrative and were not run.
- Reclassified fence 5 (`have_http_status`) from Core/Ruby-only to Rails/Active Support. The corrected mutually exclusive lane counts are 31 Core/Ruby-only, 40 Rails/Active Support, 73 persistence/factory, 10 browser/system, 4 external tooling/Appraisal, and 3 process/filesystem/CLI (161 total).
- Found that fence 12 referenced `Timeout::Error` without requiring `timeout`. Ruby 3.3.8 raised `NameError: uninitialized constant Timeout` without the require. Added `require "timeout"` to the example.
- The remaining 14 Core configuration/expectation/helper fragments passed individual `ruby -c` checks. These are syntax checks, not RSpec runtime evidence.
- Retried pinned RSpec 3.13.2 installation. No local gem/system package/cache was found, and RubyGems DNS resolution still fails. Current RSpec handbook-fence runtime remains 0/161.

## RSpec spec-block readiness audit — 2.63.0

- The 32 Core/Ruby-only candidates are now 17 spec blocks, 8 configuration/DSL fragments, 4 expectation fragments, and 3 helper/class/matcher fragments. A second namespace scan corrected fence 70 (`ActiveSupport::Logger`) from Process/CLI and fence 71 (`ActiveSupport::Notifications`) from Core/Ruby-only into Rails/Active Support.
- The corrected mutually exclusive 161-fence counts are 32 Core/Ruby-only, 39 Rails/Active Support, 73 persistence/factory, 10 browser/system, 4 external tooling/Appraisal, and 3 process/filesystem/CLI.
- Audited 19 representative spec blocks (17 Core plus Rails fences 70 and 71). All 19 passed `ruby -c`; 14 Core blocks need consumer-owned classes, collaborators, local gems, or adapter implementations. The audit does not invent those dependencies.
- Prepared three syntax-checked RSpec candidate files: fence 83 (self-contained), fence 77 (adds `require "timeout"`), and fence 157 (loads the exact `Discount` helper from fence 156). They are not runtime-executed because RSpec 3.13.2 is not installed.
- Reattempted isolated RSpec installation; DNS resolution for `rubygems.org` failed. The audit script, JSON classifier, extracted original fences, and dependency report are retained under `source-audit/` outside the three-file reading ZIP.
- The shared Minitest release metadata was synchronized only; no Minitest example or API changed. Minitest 6.1.0 plus `minitest-mock` 5.27.0 remains unverified.

## Refined RSpec dependency triage and plain-Ruby subject probes — 2.62.0

- Corrected the v2.61 first-pass RSpec Core/pure-Ruby candidate bucket. Seventeen of its 50 candidates actually contain missed Rails/Active Support, persistence, browser, or WebMock markers. The refined primary lanes are: 33 RSpec Core/Ruby-only candidates, 37 Rails/Active Support, 73 persistence/factory, 10 browser/system, 4 external tooling/Appraisal, and 4 process/filesystem/CLI (161 total).
- Audited the remaining 33 candidate fences by shape: 18 RSpec spec blocks, 8 configuration/DSL fragments, 4 expectation fragments, and 3 Ruby helper/class/matcher fragments. Fences 44 and 154 require local libraries. A candidate label is not a runtime-readiness guarantee.
- Ran plain-Ruby behavior probes against the exact source of fence 80 (`wait_until`) and fence 156 (`Discount`): 2 source fences, 8 checks, 0 failures. No RSpec library was loaded and no RSpec example was counted as executed.
- Reattempted isolated installation of `rspec` 3.13.2. RubyGems DNS again failed for `rubygems.org`, and `require "rspec/core"` remains unavailable. All 161 RSpec and 148 Minitest Ruby fences pass `ruby -c` under Ruby 3.3.8.
- Reproducible audit artifacts are kept outside the three-file documentation ZIP: `source-audit/classify-rspec-fences.py`, `source-audit/rspec-fence-triage-v2.62.0.json`, and `source-audit/rspec-pure-ruby-subject-probe.rb`.
- Full RSpec handbook execution, Rails application execution for the handbook fences, Minitest 6.1 runtime, and all adapter-specific lanes remain open.

## RSpec handbook-fence dependency triage and CI scope — 2.61.0

- Classified all 161 current RSpec Ruby fences into mutually exclusive primary execution lanes: 50 RSpec Core/pure-Ruby candidates, 22 Rails integration, 76 persistence/factory-backed, 5 browser/system, 4 external test tooling/Appraisal, and 4 process/filesystem/CLI. This is lexical triage only; candidates are not asserted to be independently runnable, and marker counts in different dimensions overlap.
- The overlapping marker audit found Rails-specific markers in 79 blocks, factory APIs in 63, database/persistence operators in 32, async/job/mail markers in 7, upload/storage markers in 9, browser markers in 5, external test-tool/Appraisal markers in 4, process/filesystem/CLI markers in 8, and I18n markers in 6. These are routing clues, not execution outcomes.
- Re-ran Ruby syntax validation on all current RSpec fences: **161 passed, 0 syntax errors** under Ruby 3.3.8. Attempted `gem install rspec -v 3.13.2 --no-document`; installation failed because DNS could not resolve `rubygems.org`. Current RSpec handbook-fence runtime execution remains pending.
- Inspected the three Ruby-matrix job logs for [Validate skills run #2476](https://github.com/shubhamtaywade82/agentic-rails-pack/actions/runs/51576252383). Each Ruby 3.2, 3.3, and 3.4 job reported **1,105 pack RSpec examples, 0 failures, 6 pending**. These are the companion repository's own RSpec specs, not handbook fences.
- The same jobs separately ran the curated handbook runner and reported **3 examples, 0 failures** each. The runner invokes one fixed slug-normalizer spec and does not execute Markdown fences. Its validator inspected the companion pack's v2.47.0 snapshot (152 RSpec / 148 Minitest blocks), not the current 2.61.0 handbooks (161 / 148).
- The primary execution lanes and their local blockers are documented in `RSPEC.md` §68.11. The next pass should run core/pure-Ruby candidates in a minimal RSpec harness, then test Rails/persistence groups against explicit Rails/RSpec Rails and adapter bundles, with isolated browser and tooling lanes.

## RSpec Rails application-execution evidence — 2.60.0

- Inspected the companion [`agentic-rails-pack` changelog](https://github.com/shubhamtaywade82/agentic-rails-pack/blob/773c5168dcd3f0c3d74de5e7fa6e037937d6d324/CHANGELOG.md), which records six RSpec testing patterns built from a Rails 8.0 application using `rspec-rails` 8.0. Their combined run completed **15 examples with 0 failures**.
- The six recorded patterns cover request specs, Active Job and mail enqueue assertions, mailer behavior, FactoryBot traits, shared contract examples, and verifying doubles. Three deliberate mutations (removed enqueue, ignored order status, renamed gateway keyword) each failed the suite.
- The same Iteration 135 record describes a separate `rspec-request-contract` reference run with **4 examples** and four request-spec mutations that each failed.
- This is application-executed evidence for the named companion examples. It does not certify the 161 current RSpec handbook fences, the exact RSpec Core version resolved in the separate Rails app, or all Rails adapters. The pack's RSpec 3.13 lockfile does not itself contain `rspec-rails`.
- The 12-example Rails-fixture control gate mentioned in the 2.55 evidence is separate: those controls validate Rails fixture files as static source and do not boot/run the Rails examples. Do not combine that result with the 15+4 Rails application runs.
- The current local container still has no Rails/RSpec Rails gems or consuming Rails application lockfile. Local reproduction remains blocked; the RSpec 3.13 installation attempt failed because DNS could not resolve `rubygems.org`.

## RSpec 3.13 CI-evidence scope audit — 2.59.0

- Inspected the public [`agentic-rails-pack` main branch](https://github.com/shubhamtaywade82/agentic-rails-pack) at commit [`773c5168dcd3f0c3d74de5e7fa6e037937d6d324`](https://github.com/shubhamtaywade82/agentic-rails-pack/commit/773c5168dcd3f0c3d74de5e7fa6e037937d6d324). The branch still points to the commit used by successful [Validate skills run #2476](https://github.com/shubhamtaywade82/agentic-rails-pack/actions/runs/51576252383); no newer relevant validation run was present in the latest Actions history inspected on 2026-12-26.
- Confirmed the exact lockfile versions: `rspec` 3.13.2, `rspec-core` 3.13.7, `rspec-expectations` 3.13.6, `rspec-mocks` 3.13.9, and `rspec-support` 3.13.8.
- The successful Ruby 3.2, 3.3, and 3.4 CI jobs each executed **3 RSpec examples with 0 failures**. These are real RSpec runtime results using the locked 3.13 component line.
- The CI script [`scripts/execute_testing_handbook_examples.rb`](https://github.com/shubhamtaywade82/agentic-rails-pack/blob/773c5168dcd3f0c3d74de5e7fa6e037937d6d324/scripts/execute_testing_handbook_examples.rb) runs the fixed `spec/testing_handbook_examples/slug_normalizer_spec.rb` file. It does **not** extract or execute fenced Ruby examples from `docs/testing/RSPEC.md`.
- The CI validator [`scripts/validate_testing_handbooks.rb`](https://github.com/shubhamtaywade82/agentic-rails-pack/blob/773c5168dcd3f0c3d74de5e7fa6e037937d6d324/scripts/validate_testing_handbooks.rb) parses the Markdown snapshot and syntax-checks code fences. The run reported handbook snapshot 2.47.0 with 152 RSpec and 148 Minitest Ruby blocks; it did not runtime-execute those blocks.
- The current local 2.59.0 handbooks contain 161 RSpec and 148 Minitest Ruby fences. All 309 pass local Ruby syntax validation. A focused scan of the 161 RSpec executable blocks found no RSpec 1-era `should` expectations, `should_receive`, `stub!`, `mock_model`, `stub_model`, or `Spec::Runner` usage. Historical API names remain only in explanatory source-provenance text.
- Local runtime status: Ruby 3.3.8 and Bundler 2.5.22 are available; the Bundler executable exists at its gem path but is not on `PATH`. The RSpec meta-gem and all RSpec component gems are absent from the installed gem set and local cache. Therefore current-handbook RSpec runtime execution remains open.


## Minitest 6.1 exact-source compatibility audit — 2.58.0

- Reviewed the exact upstream source tags: [Minitest v6.1.0](https://github.com/minitest/minitest/tree/v6.1.0) and [minitest-mock v5.27.0](https://github.com/minitest/minitest-mock/tree/v5.27.0).
- Confirmed the Minitest 6 split: Minitest core no longer bundles `minitest/mock`; `Minitest::Mock`, `assert_mock`, and `Object#stub` are supplied by the separate `minitest-mock` package and loaded through `require "minitest/mock"` after the test framework bootstrap.
- Found two advanced Ruby examples that constructed `Minitest::Mock` without explicitly loading the extracted integration. Added `require "minitest/mock"` to both; the command test example also explicitly requires `stringio`.
- Executed both corrected advanced snippets in a focused Ruby 3.3.8 / Minitest 5.20.0 harness: **2 tests, 4 assertions, 0 failures, 0 errors, 0 skips**. The examples successfully load the mock integration and verify the positional-hash mock contract. This does **not** certify Minitest 6 runtime behavior.
- Minitest 6.1.0 plus `minitest-mock` 5.27.0 were not installed or executed: no local gem cache is available, DNS resolution for `rubygems.org` fails, and raw source downloads cannot be transferred into the local runtime. The source review is therefore static/API evidence only.

## Runtime verification follow-up — 2.57.0

- Executed a fresh isolated probe with Ruby 3.3.8 and installed Minitest 5.20.0: **10 tests, 28 assertions, 0 failures, 0 errors, 0 skips**.
- Coverage includes a reusable contract module; `Minitest::Mock` argument matching, ordered expectations, and `assert_mock`; `Object#stub` restoration after normal completion and an exception; setup/teardown lifecycle; `assert_raises` with exception details; `assert_nil`; `assert_output`; and the Minitest::Spec `_()` expectation wrapper.
- This probe executes selected Minitest 5 APIs represented by the current guide. It is not an execution of all 148 Minitest fences and does not verify Minitest 6.1 or Rails adapters.
- RSpec remains syntax-checked only in this environment: the RSpec gems are absent, RubyGems DNS/network access is unavailable, and no local gem cache contains the required packages. The earlier pack CI run executed a curated RSpec example under the locked 3.13 line, but against its v2.47.0 embedded handbook snapshot, not these current handbooks.
- Rails, `rspec-rails`, Minitest 6.1, `minitest-mock` 5.27.0, database/storage/queue adapters, and browser/system drivers are not installed in this local container. No consuming Rails app or consumer lockfile is mounted here. The separate companion-pack Rails 8.0 / `rspec-rails` 8.0 executions recorded in v2.60.0 provide scoped application evidence, but do not certify this handbook or the adapters listed above.

## Pack CI runtime evidence — 2026-12-24

- Source repository: [`shubhamtaywade82/agentic-rails-pack`](https://github.com/shubhamtaywade82/agentic-rails-pack), commit [`773c5168dcd3f0c3d74de5e7fa6e037937d6d324`](https://github.com/shubhamtaywade82/agentic-rails-pack/commit/773c5168dcd3f0c3d74de5e7fa6e037937d6d324); successful [Validate skills run #2476](https://github.com/shubhamtaywade82/agentic-rails-pack/actions/runs/51576252383).
- The Ruby 3.2, 3.3, and 3.4 matrix jobs each ran `scripts/execute_testing_handbook_examples.rb`. Each run reported **3 RSpec examples, 0 failures** and **3 Minitest tests, 3 assertions, 0 failures**. Minitest versions were 5.25.1 (Ruby 3.2), 5.20.0 (Ruby 3.3), and 5.25.4 (Ruby 3.4); the RSpec bundle used the pack's locked 3.13 line.
- Scope limitation: the script runs one curated RSpec spec and one curated Minitest test for a slug-normalizer example. The same CI validation output identified its embedded handbook snapshot as **2.47.0** (152 RSpec / 148 Minitest Ruby blocks), not the current 2.58.0 files (161 / 148 blocks). Treat this as representative cross-version runtime evidence, not exhaustive execution of the current handbooks.
- The separate Rails fixture gate completed 12 RSpec control examples without failures. Its verifier explicitly marks those Rails fixture test files as static-only; it checks parsing, assertion presence, framework choice, expected behavior markers, and test-only dependency placement. It does **not** execute the Minitest 6.1.0 fixture or certify Rails runtime behavior. This is distinct from the Rails 8.0 / `rspec-rails` 8.0 application executions later recorded under v2.60.0.
- The Minitest 6.1.0 fixture pins `minitest` 6.1.0 and its reference solution pins `minitest-mock` 5.27.0 as a test dependency. This demonstrates the intended fixture lockfile and policy checks, not successful Minitest 6 execution.

## Runtime verification follow-up — 2.56.0

- Re-ran a focused Minitest 5.20.0 probe against the locally installed runtime: **6 tests, 9 assertions, 0 failures, 0 errors, 0 skips**. It exercises reusable contract-module behavior, `Minitest::Mock` expectation verification, `Object#stub` restoration after normal and exceptional completion, per-test setup/teardown, and the `Minitest::Spec` expectation wrapper.
- Rechecked all current Ruby fences: **161 RSpec** and **148 Minitest** blocks; zero `ruby -c` syntax errors.
- Scanned only executable Minitest Ruby fences for the documented Minitest 6 removals (`MiniTest::Unit::TestCase`, `assert_send`, `Runnable#test_order`, `ENV["N"]`, and nil equality assertions); no occurrences were found. Historical mentions in prose are intentionally excluded from this executable-code scan.
- This is additional Minitest 5.20.0 evidence, not a Minitest 6.1.0 result. RSpec 3.13 and Minitest 6.1 remain unexecuted because the required gems are unavailable in this environment and network/DNS access to RubyGems is blocked. No consuming Rails application or lockfile is available, so Rails adapter/runtime certification remains open.

## Runtime verification follow-up — 2.54.0

- Runtime environment: Ruby 3.3.8; Minitest 5.20.0; Bundler gem 2.5.22. The `bundle` executable is not available on `PATH`.
- Re-ran a temporary Minitest smoke suite: **8 tests, 14 assertions, 0 failures, 0 errors, 0 skips**. It covers a reusable role-contract module, mock response and verification, scoped stub restoration after normal and exceptional exits, per-test setup, exception assertions, explicit nil assertions, and Minitest::Spec wrapped-value expectations.
- Attempted to install RSpec 3.13.2, Minitest 6.1.0, and `minitest-mock` independently. Each installation failed because DNS could not resolve `rubygems.org`; none of these gems is available in the local gem installation/cache. RSpec runtime and Minitest 6 runtime therefore remain unexecuted.
- No consuming Rails application or its `Gemfile.lock`, `rails_helper.rb`, or `test_helper.rb` is present. Rails, `rspec-rails`, database/storage/queue adapters, and browser/system-test integrations remain unverified.
- All **161 RSpec** and **148 Minitest** Ruby fenced examples passed `ruby -c`; no syntax errors. Top-level sections remain contiguous (73 / 74), fenced blocks are balanced, and the framework-boundary scan found no cross-framework test API examples.
- The README's 38 links to handbook section anchors resolve. The release ZIP contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passes integrity verification.

## Runtime verification — 2.53.0

- Executed a temporary, isolated Minitest smoke suite using Ruby 3.3.8 and the installed Minitest 5.20.0: **7 tests, 12 assertions, 0 failures, 0 errors, 0 skips**.
- The runtime cases exercise representative handbook patterns: a reusable contract module with two tests; `Minitest::Mock` expectations verified with `assert_mock`; `Object#stub` scoped replacement and restoration after both normal completion and an exception; per-test `setup`/`teardown`; and `Minitest::Spec` with the `_()` expectation wrapper.
- The test harness used small stand-in collaborators and no Rails/database/external services. It validates the demonstrated Minitest APIs in Minitest 5.20.0, not a consuming application's Rails integration.
- RSpec runtime execution was not possible: RSpec gems are absent. The Bundler 2.5.22 gem is installed, but the `bundle` executable is not on `PATH`; DNS/network access to `rubygems.org` failed, preventing installation of the locked 3.13 series. The 161 RSpec Ruby fences remain syntax-checked only.
- Rails, `rspec-rails`, database/storage/queue adapters, and browser/system-test runtime were not available. No consuming application's `Gemfile.lock`, Rails app, `rails_helper.rb`, or `test_helper.rb` is present in the workspace. Therefore no Rails adapter compatibility claim is made.
- Minitest 6.1.0 was not installed or executed; its compatibility boundary remains based on the upstream release history reviewed in v2.52.0. Do not interpret the Minitest 5.20.0 smoke test as Minitest 6 verification.

## Source-to-document coverage matrix

| Supplied source | Reviewed scope | RSpec guide | Minitest guide | Audit outcome |
|---|---|---|---|---|
| *Effective Testing with RSpec 3* (2017) | Chapters 1–15 | Primary source | — | Added version-checked RSpec lifecycle, matcher, metadata, filtering, and test-double guidance. |
| *The RSpec Book* (2009 beta printing) | Chapters 10–15; selected Chapter 23 Rails examples | Primary historical source | — | Added a small number of still-useful organization/extension practices; RSpec 1 APIs and Rails examples remain explicitly historical. |
| *Learn Rails 6* (2021) | Testing material in Chapters 4, 6–8, 10 | RSpec Rails examples | Rails boundary context only | Preserved useful Rails testing boundaries; RSpec/Rails 6-era versions are not current defaults. |
| *Clean Ruby* (2019) | Chapter 7 | RSpec examples and TDD | Framework-neutral TDD | Red–Green–Refactor and readable behavior descriptions were already covered; no homemade runner was adopted. |
| *The Ruby Workshop* (2019) | Testing-oriented exercises in Chapters 6–7 | No distinct RSpec practice found | Minitest examples | Autorun, test discovery, assertions, exceptions, scoped stubs, fixtures, and service-object examples were already represented. |
| *Pro Active Record* (2007) | Chapter 6 | — | Historical Active Record testing examples | Used as anti-pattern evidence; old Test::Unit-era APIs and database assumptions are not current Minitest guidance. |
| *Practical Object-Oriented Design*, 2nd ed. (2019) | Chapter 9, printed pp. 193–244 | Framework-neutral principles expressed with RSpec | Minitest examples | Added message-boundary ownership, command/query separation, reusable role contracts, and inherited-interface testing. |
| *The Well-Grounded Rubyist*, 2nd ed. (2014) | Chapter 15.5 | — | Minitest example | Confirmed lifecycle, assertion, discovery, seed, and runner failure semantics; legacy spelling is not copied. |
| *Programming Ruby 3.3* (2024) | Chapter 13, PDF pp. 95–102 | Framework-selection comparison | Minitest examples | Confirmed existing unit-isolation, autorun, mocks, runner, and seed guidance; no duplicate rule added. |
| *Design Patterns in Ruby* catalogue | Supplied 3-page Refactoring.Guru catalogue | No testing content | No testing content | Audited all pages; pattern summaries/links only. |
| *Ruby - Code Reasoning & Benchmark* | Supplied 2-page Turing senior-role description | No RSpec-specific method | No Minitest-specific method | Competency expectations only; no test cases, harness, or benchmark protocol. Existing handbook guidance already covers edge cases and benchmark separation. |

The matrix records source contribution, not an assertion that every example from a historical source remains executable today. Exact APIs must still be checked against the consuming application's locked Ruby, RSpec, Minitest, Rails, and adapter versions.

## Semantic consistency audit — 2.51.0

- Reviewed lifecycle guidance (`before(:context)`/per-example hooks in RSpec; Minitest setup/teardown), mocks and stubs, incoming/outgoing message ownership, command-versus-query expectations, reusable role contracts, retries, transaction/concurrency testing, parallel-worker isolation, flaky-test reruns/quarantine, and test-review checklists.
- No material contradictions were found between the core principles and the detailed Rails/concurrency/reliability sections. Context-specific reminders (for example, Minitest mock thread-safety) remain repeated where they protect a distinct workflow; they are not copied wholesale paragraphs.
- Corrected one misleading RSpec example that configured `deliver` as a constructor stub and then separately expected the same call. The expectation now owns the return value via `and_return(true)`.
- This was a semantic/documentation review, not an application runtime or external-adapter compatibility certification. Version-sensitive APIs remain subject to the following compatibility audit against the target application's lockfile.

## API compatibility audit — 2.52.0

- Inspected the current `agentic-rails-pack` `Gemfile` and `Gemfile.lock`. The lock resolves `rspec` 3.13.2, `rspec-core` 3.13.7, `rspec-expectations` 3.13.6, `rspec-mocks` 3.13.9, `rspec-support` 3.13.8, and `rubocop-rspec` 3.10.2. Corrected references that had incorrectly called the `rspec` meta-gem version the RSpec Core version.
- Confirmed the pack lockfile does not include Rails, `rspec-rails`, Minitest, or `minitest-mock`. Rails/RSpec Rails and Minitest compatibility for a consumer must be determined from that consumer's own lockfile and the matching upstream support documentation.
- Reviewed official RSpec 3.13 documentation for the version-sensitive Core, Expectations, and Mocks APIs used in the RSpec handbook. The current pack's pinned component versions remain within the 3.13 series. No Rails adapter runtime claim is made.
- Reviewed Minitest 6.0/6.1 release history. Added a migration note for removed legacy namespaces, Object-mixed expectations, removed assertions, runner/parallel configuration changes, and the extraction of mock/stub APIs to the separate `minitest-mock` gem.
- Minitest smoke execution in this environment remains limited to the installed Minitest 5.20.0. Minitest 6.1.0 documentation was reviewed, but Minitest 6.1.0 was not runtime-installed here. No Rails, RSpec Rails, database, queue, or browser runtime integration was executed.
- Official references reviewed: [RSpec 3.13 documentation](https://rspec.info/documentation/3.13/), [RSpec Rails support matrix](https://github.com/rspec/rspec-rails), [Minitest change history](https://github.com/minitest/minitest/blob/master/History.rdoc), [minitest-mock](https://github.com/minitest/minitest-mock), and [Rails 8.1 testing guide](https://guides.rubyonrails.org/v8.1/testing.html).

## Source-audit checkpoint

- **Reviewed:** all sources listed in the source-to-document matrix above, including *Ruby - Code Reasoning & Benchmark* and the *Design Patterns in Ruby* catalogue, each retained as non-contributing sources where no framework-specific testing method was supplied.
- **Outcome:** Source claims and framework-specific examples are assigned to their canonical guide. Shared test-design principles are translated carefully without mixing RSpec hooks/matchers/doubles with Minitest lifecycle/assertions/mocks. The POOD chapter contributed the last substantive additions; subsequent source reviews did not justify more rules.
- **Scope boundary:** Only RSpec/Minitest testing practices were extracted. General Ruby/Rails design advice, Cucumber workflow material, and obsolete Rails controller/view implementation patterns remain outside this workstream.

## v2.31 review outcome (historical snapshot)

- RSpec handbook: 62 contiguous top-level sections; Minitest handbook: 63 contiguous top-level sections.
- All numbered third-level headings match their parent sections; 28 stale Minitest labels were corrected.
- 138 RSpec and 137 Minitest Ruby code blocks passed `ruby -c`.
- All fenced Bash, shell, and YAML examples passed their respective syntax/parse checks.
- No identical Ruby code blocks or duplicate long-form prose paragraphs were detected within either handbook.
- A framework-boundary scan found no Minitest assertion/test-case examples embedded in RSpec Ruby blocks and no `RSpec.describe` examples embedded in Minitest Ruby blocks.
- These are static documentation checks. The examples were not executed against a consuming Rails application, database, browser, or external adapter.

## v2.32.0 validation

- RSpec and Minitest Ruby fenced examples were syntax-checked independently with the Ruby interpreter.
- Bash, shell, and YAML fenced examples were rechecked for syntax/parse validity.
- Markdown fences, numbered headings, parent/subsection numbering, README anchors, and version metadata were checked.
- The release ZIP contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passes archive integrity verification.
- These checks do not execute the examples in a Rails application or verify a production Rake task, executable, adapter, or external command.

## v2.33.0 validation

- RSpec and Minitest Ruby examples were syntax-checked independently with `ruby -c`.
- Existing Bash, shell, and YAML code fences were rechecked for syntax/parse validity.
- Numbered sections, subsection-parent alignment, Markdown fences, README local anchors, and current-version metadata were checked.
- The v2.33.0 archive contains exactly the three maintained Markdown files and passes ZIP integrity verification.
- The checks are static documentation validation; no application boot or reload test was executed against a consuming Rails repository.

## Coverage index

The handbook section numbers intentionally differ because the introductory RSpec and Minitest structures are not identical. Use the section titles in the linked documents as the final locator.

| Testing concern | RSpec sections | Minitest sections |
|---|---:|---:|
| Foundations, organization, expectations/assertions, doubles, Rails setup, data, determinism, TDD, commands | [1–14](RSPEC.md#1-purpose-and-boundaries) | [1–15](MINITEST.md#1-purpose-and-boundaries) |
| Services/collaborators, jobs/mailers, external HTTP, database transactions/concurrency, idempotency | [15–19](RSPEC.md#15-advanced-service-and-collaboration-testing) | [16–20](MINITEST.md#16-advanced-service-and-collaboration-testing) |
| Review quality, flaky-test diagnosis, test-suite performance, coverage, mutation/property/fuzz testing | [20–23](RSPEC.md#20-reviewing-test-quality) | [21–24](MINITEST.md#21-reviewing-test-quality) |
| Security and browser/API security | [24–25](RSPEC.md#24-security-focused-testing) | [25–26](MINITEST.md#25-security-focused-testing) |
| Rails feature integrations, CI/parallelism, reusable gems, engines, compatibility, consumer contracts | [26–31](RSPEC.md#26-advanced-rails-feature-and-integration-testing) | [27–32](MINITEST.md#27-advanced-rails-feature-and-integration-testing) |
| Active Record lifecycle, request/response, browser/system, API boundary contracts | [32–35](RSPEC.md#32-advanced-active-record-behavior-and-lifecycle-testing) | [33–36](MINITEST.md#33-advanced-active-record-behavior-and-lifecycle-testing) |
| Time and clocks, observability, quality signals, concurrency, distributed workflows, test data, lifecycle isolation | [36–42](RSPEC.md#36-time-time-zones-scheduling-and-cache-expiration-testing) | [37–43](MINITEST.md#37-time-time-zones-scheduling-and-cache-expiration-testing) |
| Rails security, authentication/identity, uploads and ingestion | [43–45](RSPEC.md#43-advanced-rails-security-and-authorization-testing) | [44–46](MINITEST.md#44-advanced-rails-security-and-authorization-testing) |
| API serialization, GraphQL, Action Cable, caching, Active Storage, Action Mailbox/Action Text, Action Mailer | [46–52](RSPEC.md#46-advanced-rails-api-and-serialization-edge-case-testing) | [47–53](MINITEST.md#47-advanced-rails-api-and-serialization-edge-case-testing) |
| I18n/localization, Active Record Encryption, credentials/secrets/key management | [53–55](RSPEC.md#53-advanced-rails-internationalization-i18n-and-localization-testing) | [54–56](MINITEST.md#54-advanced-rails-internationalization-i18n-and-localization-testing) |
| Migrations/schema evolution, multiple databases/sharding, authorization policies, performance, engine/plugin contracts | [56–60](RSPEC.md#56-advanced-database-migration-schema-evolution-and-production-safe-migration-testing) | [57–61](MINITEST.md#57-advanced-database-migration-schema-evolution-and-production-safe-migration-testing) |
| CLI, Rake tasks, Rails command entry points, subprocesses, and executable packaging | [61](RSPEC.md#61-advanced-cli-rake-task-and-rails-command-entry-testing) | [62](MINITEST.md#62-advanced-cli-rake-task-and-rails-command-entry-testing) |
| Rails boot, initialization, Zeitwerk autoloading, eager loading, and reload lifecycle | [62](RSPEC.md#62-advanced-rails-boot-initialization-zeitwerk-autoloading-and-reload-lifecycle-testing) | [63](MINITEST.md#63-advanced-rails-boot-initialization-zeitwerk-autoloading-and-reload-lifecycle-testing) |
| Ruby/Rails upgrade compatibility, CI pipeline reliability, mutation effectiveness, accessibility, and feature rollout | [63–67](RSPEC.md#63-advanced-ruby-and-rails-upgrade-compatibility-deprecation-and-support-matrix-testing) | [64–68](MINITEST.md#64-advanced-ruby-and-rails-upgrade-compatibility-deprecation-and-support-matrix-testing) |
| Documentation correctness, executable examples, and API-version audit | [68](RSPEC.md#68-documentation-correctness-executable-examples-and-api-version-audit) | [69](MINITEST.md#69-documentation-correctness-executable-examples-and-api-version-audit) |
| Test architecture and reusable testing-pattern design | [69](RSPEC.md#69-test-architecture-and-reusable-testing-pattern-design) | [70](MINITEST.md#70-test-architecture-and-reusable-testing-pattern-design) |
| Advanced test-data reliability and reference-dataset lifecycle | [70](RSPEC.md#70-advanced-test-data-reliability-reproducibility-and-reference-dataset-lifecycle) | [71](MINITEST.md#71-advanced-test-data-reliability-reproducibility-and-reference-dataset-lifecycle) |
| Final testing coverage assessment and release governance | [71](RSPEC.md#71-final-testing-coverage-assessment-release-gates-and-maintenance-governance) | [72](MINITEST.md#72-final-testing-coverage-assessment-release-gates-and-maintenance-governance) |
| Sources/provenance and change log | [72–73](RSPEC.md#72-sources-and-provenance) | [73–74](MINITEST.md#73-sources-and-provenance) |

## Framework boundary map

These are common Rails test boundaries, not a claim that the frameworks expose identical APIs. Exact metadata, helpers, matchers, and assertions must be checked against the installed versions.

| Behavior boundary | RSpec Rails | Rails/Minitest |
|---|---|---|
| Model/unit | `type: :model` or a plain RSpec group | `ActiveSupport::TestCase` or `Minitest::Test` |
| Request/HTTP | `type: :request` | `ActionDispatch::IntegrationTest` |
| Browser journey | `type: :system` | `ApplicationSystemTestCase` / `ActionDispatch::SystemTestCase` |
| Active Job | `type: :job` and RSpec Rails job matchers | `ActiveJob::TestCase` and enqueue/perform assertions |
| Mailer | `type: :mailer` and mailer matchers | `ActionMailer::TestCase` and mail assertions |
| Action Cable channel | `type: :channel` | `ActionCable::Channel::TestCase` |
| Action Cable connection | `type: :channel` with the connection helpers supported by the installed RSpec Rails integration | `ActionCable::Connection::TestCase` |

Do not mechanically translate `expect(...).to` into `assert_*` by name alone. Preserve the behavior being specified, test lifecycle, matcher/assertion semantics, and framework-native helpers. RSpec hooks/metadata/shared examples and Minitest setup/teardown/test methods/parallelization are framework-specific.

## API and version compatibility policy

| Layer | Source of truth | Required check |
|---|---|---|
| Ruby language/runtime | Consuming application's `.ruby-version`, Gemfile, and CI matrix | The pack's Gemfile comment advertises an MRI 3.2+ runtime floor; there is no root `.ruby-version` pin. Validate each consumer's supported Ruby versions. |
| RSpec Core/Expectations/Mocks | `Gemfile.lock` and matching RSpec documentation | The pack resolves `rspec` meta-gem 3.13.2, Core 3.13.7, Expectations 3.13.6, Mocks 3.13.9, and Support 3.13.8. These are separate gem versions; do not call 3.13.2 the Core version. |
| RSpec Rails | Consuming application's `Gemfile.lock` and upstream support matrix | `rspec-rails` is not in the pack lockfile. Verify the `rspec-rails` major against the target Rails release; Core alone does not establish Rails adapter compatibility. |
| Rails test helpers | Consuming application's Rails version and matching Guides/API | Rails is not a direct pack dependency. Prefer versioned Rails guides/API pages; current Rails 8.1 references do not supersede an application's older lockfile. |
| Minitest | Consuming application's `Gemfile.lock` and matching Minitest docs | Minitest and `minitest-mock` are not direct pack dependencies. Minitest 6 has breaking changes; its mock integration is a separate `minitest-mock` gem. See the Minitest guide's §1.1. |
| Database/storage/queue adapters | Lockfile, adapter docs, and test configuration | Verify backend-specific behavior separately; in-memory/test adapters do not prove production adapter behavior. |
| External test libraries | Lockfile and the library's matching docs | Verify VCR/WebMock/Capybara/FactoryBot/PropCheck/Mutant APIs against actual installed versions. |

The pack's checked-in lockfile resolves `rspec` **3.13.2**, `rspec-core` **3.13.7**, `rspec-expectations` **3.13.6**, `rspec-mocks` **3.13.9**, `rspec-support` **3.13.8**, and `rubocop-rspec` **3.10.2**. It does not list Rails, `rspec-rails`, Minitest, or `minitest-mock` as direct dependencies. `MINITEST.md` is a consumer reference for Minitest-based Ruby/Rails applications, not a recommendation to add Minitest to the pack.

## Documentation quality gate

Before adding or changing guidance:

1. Search both handbooks for an existing concept and extend the existing section rather than duplicating it.
2. Preserve framework boundaries: RSpec examples use RSpec syntax; Minitest examples use Minitest/Rails test-case syntax.
3. Confirm every version-sensitive API against the target lockfile and matching official documentation.
4. Make each example self-contained enough to explain its setup assumptions; label application-specific helpers such as `sign_in`, `create`, and `users(:member)` as dependencies on the host test suite where necessary.
5. Keep assertions behavior-oriented and deterministic. Do not add arbitrary sleeps, real network calls, production credentials, or real cloud resources to ordinary examples.
6. Run syntax checks for fenced Ruby snippets, then run relevant focused tests in a real consuming application before claiming runtime verification.
7. Check Markdown fences, section numbering, local links, source links, README version metadata, and ZIP integrity before release.
8. Report syntax validation separately from application test execution, adapter integration, performance measurements, or browser verification.

## Relationship to the pack

These handbooks are the consolidated learning/reference layer. The agent-executable operational guidance remains in [`skills/rails-test-engineering/SKILL.md`](../../skills/rails-test-engineering/SKILL.md) and its focused references. Use that skill to select test boundaries, inspect a target repository, preserve its existing test framework, and choose the right specialized reference. Focused implementation patterns live in [`patterns/testing/`](../../patterns/testing/).

Repository-specific workflow rules belong in the executable skill and focused patterns. The handbooks explain testing concepts and framework APIs; they do not replace repository inspection, CI policy, or the target application's installed dependencies. The `../../skills/` and `../../patterns/` links resolve in a full `agentic-rails-pack` checkout; the standalone three-file ZIP intentionally does not include those companion directories.

## 2.66.0 validation

- RSpec: 161/161 Ruby fences passed `ruby -c`; Minitest: 148/148 passed `ruby -c`; 0 syntax errors.
- Dependency classifier covers 161 fences with mutually exclusive lanes of 32 Core/Ruby-only, 38 Rails/Active Support/I18n, 72 persistence/factory, 10 browser/system, 6 external tooling/Appraisal, and 3 process/filesystem/CLI; classifier regression checks passed 9/9.
- Persistence/factory review audited the 73 prior-lane candidates; fence 152 moved to Rails. Fixed undefined setup, after-commit/spy lifecycle, missing BigDecimal/JSON/StringIO loads, disposable migration database isolation, and Rails re-initialization. Fence 148 also received the missing StringIO require from the next process lane.
- Current handbook RSpec execution remains 0/161. RSpec 3.13.2 installation failed because DNS could not resolve `rubygems.org`; Rails/Active Record adapter runtime is not available.
- Release review preserves the distinction between syntax checks, source/API review, isolated Ruby probes, RSpec runtime, Rails application runtime, and adapter verification.

## Final release review — 2.66.0

- RSpec and Minitest headers, README current-release metadata, handbook change logs, and README release history agree on 2.66.0.
- RSpec and Minitest Ruby fence totals reconcile to 161 and 148; all pass `ruby -c` under Ruby 3.3.8.
- RSpec dependency classifier assigns every fence exactly once and passes 9 regression cases; the JSON inventory records each fence and its primary lane.
- The release ZIP contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md`; archive integrity and byte-for-byte comparisons are checked after packaging.
- Runtime limitations are explicit: RSpec handbook-fence execution 0/161; Minitest 6.1.0 / `minitest-mock` 5.27.0 and Rails/Active Record adapter execution remain pending.

## Release history

| Version | Summary |
|---|---|
| **2.78.0** | Executed five exact RSpec Core handbook examples on Ruby 3.2–3.4 (5 per version, 0 failures/pending); verified source hashes before execution. Remaining 156/161 handbook examples and Rails/adapter integrations remain unexecuted. |
| **2.77.0** | Audited eight browser/system fences; clarified sequential named-session semantics, commit-visible database setup, Active Storage Disk-root cleanup, and the built-in RSpec Rails failure-screenshot lifecycle; 5 documentation regression checks passed, syntax clean, browser runtime remains unverified. |
| **2.76.0** | Persistence/factory audit across 72 RSpec fences: database uniqueness and outbox rollback proofs, tenant/time context restoration, Active Storage cleanup, encrypted-data failure tests, and migration-helper failure cleanup; source/syntax checked, runtime remains dependency blocked. |
| **2.75.0** | Audited 38 Rails / Active Support / I18n fences; fixed explicit Rails/JSON/Open3/RbConfig loading and Active Storage file cleanup; corrected the historical lane execution count. Rails/RSpec runtime remains package-DNS blocked. |
| **2.74.0** | Audited 14 consumer-dependent RSpec Core specs; clarified consumer-owned API assumptions; made the five-example runner self-extracting and executable. Runtime remains blocked by missing pinned gems. |
| **2.73.0** | RSpec Core configuration/DSL and expectation fragment audit; safer bounded polling helper; RSpec remains blocked from runtime execution by package-source DNS. |
| **2.72.0** | Added current RSpec readiness matrix; corrected 4-source-fence / 5-example prepared-batch accounting; documented 14 host-dependent Core spec contracts, runner verification and package DNS blocker; runtime remains 0/161. |
| **2.71.0** | Added a standalone, pinned RSpec Core Gemfile/lockfile for the prepared five-example batch; the runner defaults to the isolated bundle and checks all six package versions; documented the application-owned `failing_transport` fixture; runtime remains blocked by DNS and missing `bundle` executable. |
| **2.70.0** | Re-routed the optional-adapter subprocess spec to Process/filesystem/CLI; used `Bundler.with_unbundled_env` for a core-only bundle; added exact RSpec component preflight to the prepared runner; 12 classifier checks and 4 process-lane syntax checks pass; runtime remains blocked by RubyGems DNS and missing `bundle` executable. |
| **2.69.0** | Ran a supplementary Minitest behavior probe (7 runs / 14 assertions; explicitly not RSpec execution) and corrected the thread example to surface worker exceptions; RSpec install remains DNS-blocked. |
| **2.68.0** | Audited all 34 RSpec Core/Ruby-only candidates; fixed fallback/specific stub order, Ruby 3 keyword-argument spy matching, and nested cleanup guarantees; runtime remains DNS-blocked. |
| **2.67.0** | Audited browser/system, external dependency/tooling, and process/CLI lanes; fixed Capybara matchers and setup, Appraisal constraints, missing dependencies, and classifier false positives; 11 classifier tests pass; runtime remains DNS-blocked. |
| **2.66.0** | Audited the 73 prior persistence/factory candidates; moved fence 152 to Rails; fixed missing setup, `after_commit`/spy lifecycle, cache cleanup, standard-library loads, disposable migration DB isolation, and Rails boot lifecycle; runtime remains blocked by RubyGems DNS. |
| **2.65.0** | Audited the 37 Rails/Active Support/I18n fences; corrected three classifier false positives; fixed setup, transaction, spy lifecycle, cache isolation, and secret-safe assertion defects; RSpec runtime remains blocked by RubyGems DNS. |
| **2.64.0** | Reviewed RSpec Core configuration APIs; re-routed Rails `have_http_status`; added missing `require "timeout"`; 14 fragment syntax checks passed; runtime blocked by RubyGems DNS. |
| **2.63.0** | Corrected two CamelCase ActiveSupport marker misses; final lanes are 32 Core/Ruby-only, 39 Rails/Active Support, 73 persistence/factory, 10 browser/system, 4 external tooling, and 3 process/CLI. Audited 19 spec blocks (19 syntax passes), prepared 3 RSpec-ready candidates, and kept actual runtime blocked by RubyGems DNS. |
| **2.62.0** | Corrected RSpec dependency triage (17 first-pass candidates re-routed); two standalone Ruby subjects passed 8 behavior checks; RSpec runtime remains DNS-blocked. |
| **2.61.0** | Classified all 161 RSpec fences by first-pass dependency lane; verified 161 syntax checks; recorded full pack RSpec CI (1,105 examples, 6 pending) separately from the 3-example curated handbook runner; full current-handbook execution remains blocked by RubyGems DNS. |
| **2.60.0** | Added bounded Rails 8.0 / `rspec-rails` 8.0 application evidence: 15 pattern examples plus 4 request-contract examples; recorded mutation failures and kept it distinct from static-only fixture validation and exhaustive handbook execution. |
| **2.59.0** | RSpec 3.13 CI-evidence scope audit: verified locked components and successful 3-example Ruby 3.2/3.3/3.4 runs; clarified that CI does not execute current handbook fences; all 309 current Ruby fences syntax-clean. |
| **2.58.0** | Exact Minitest 6.1.0 / minitest-mock 5.27.0 source audit; fixed two advanced examples missing `require "minitest/mock"`; both snippets passed under Minitest 5.20.0 (2 tests / 4 assertions); Minitest 6 runtime remains blocked. |
| **2.57.0** | Expanded focused Minitest 5.20.0 runtime probe passed (10 tests / 28 assertions); all 309 Ruby fences remain syntax-clean; exact RSpec 3.13, Minitest 6.1, and consuming Rails runtime gates remain open. |
| **2.56.0** | Focused Minitest 5.20.0 runtime probe passed (6 tests / 9 assertions); all 309 current Ruby fences syntax-checked; executable Minitest 6 removed-API scan clean. RSpec 3.13 and Minitest 6.1 runtime gates remain open. |
| **2.55.0** | Final runtime evidence audit: recorded successful pack CI execution of curated RSpec/Minitest examples on Ruby 3.2/3.3/3.4; clarified that the CI handbook snapshot was v2.47.0 and the Minitest 6.1 Rails fixture verifier is static, not runtime execution. |
| **2.54.0** | Runtime verification follow-up: re-ran Minitest 5.20.0 smoke coverage (8 tests / 14 assertions); attempted RSpec 3.13, Minitest 6.1, and `minitest-mock` installation but DNS/network access blocked all; corrected Bundler gem-versus-executable reporting. |
| **2.53.0** | Runtime verification and final package review: representative Minitest 5.20.0 contract, mock, stub/restoration, lifecycle, and spec-style examples passed (7 tests / 12 assertions); documented unavailable RSpec, Minitest 6, and consuming Rails runtime gates. |
| **2.52.0** | API compatibility audit: corrected the actual RSpec component-version inventory and documented Minitest 6 compatibility changes, including the separate `minitest-mock` dependency; consumer Rails/RSpec Rails/Minitest versions remain lockfile-specific. |
| **2.51.0** | Semantic consistency audit across lifecycle, doubles, message ownership, retries, transaction/concurrency, flaky-test policy, and framework boundaries; clarified one RSpec verifying-double example. |
| **2.50.0** | Reconciled source-to-document coverage across the supplied testing sources; clarified RSpec/Minitest ownership, historical APIs, and non-contributing sources. |
| **2.49.0** | Audited *Ruby - Code Reasoning & Benchmark*, a two-page role description; existing edge-case and benchmark practices were already covered, and it supplied no framework-specific method to add. |
| **2.48.0** | Audited the supplied *Design Patterns in Ruby* catalogue; it contained no RSpec/Minitest APIs or testing-specific practices, so no testing guidance was added. |
| **2.47.0** | Testing-only audit of *Practical Object-Oriented Design*, Chapter 9; added message ownership, command/query interaction rules, reusable role contracts for doubles/fakes, and inherited-interface/subclass-responsibility guidance across RSpec and Minitest. |
| **2.46.0** | Source audit of *The RSpec Book* (2009 beta printing); expanded nested-group, helper-extension, and formatter guidance; RSpec 1 API boundaries documented. |
| **2.45.0** | Source audit of *Effective Testing with RSpec 3* (2017), Chapters 1–15; expanded RSpec metadata/filtering, lifecycle, matcher, and test-double guidance; verified APIs against RSpec 3.13. |
| **2.44.0** | Source audit of *The Well-Grounded Rubyist*, 2nd edition, Chapter 15.5 (PDF pp. 689–693); verified existing Minitest coverage and marked historical API naming without duplicating guidance. |
| **2.43.0** | Source audit of *Programming Ruby 3.3*, Chapter 13 (PDF pp. 95–102); verified existing coverage and improved source-to-chapter traceability without duplicating guidance. |
| **2.42.0** | Final completeness and release-governance review: risk-based behavior inventory, test-layer mapping, negative/boundary/recovery paths, async/distributed contracts, security/privacy, coverage/mutation interpretation, CI evidence, and unresolved-gap register. |
| **2.41.0** | Advanced test-data reliability: minimal datasets, reference-data lifecycle, deterministic factories/fixtures, persistence semantics, time/locale identity, tenant/shard/worker isolation, anonymized production-shaped data, cleanup, and reproducibility. |
| **2.40.0** | Test architecture and reusable patterns: test-boundary selection, shared examples/contracts, support-helper design, verifying doubles/fakes, lifecycle cleanup, adapter-specific contracts, and anti-overengineering guidance. |
| **2.39.0** | Documentation correctness and version audit: evidence hierarchy, dependency/adapter version traceability, example verification labels, host assumptions, public APIs, RSpec/Minitest separation, source links, and release checklist. |
| **2.38.0** | Feature-flag and progressive-delivery testing: targeting context, deterministic cohorts, default/fallback behavior, provider failure, kill switches, cache invalidation, privacy, and rollout transitions. |
| **2.37.0** | Accessibility regression testing: semantic HTML, accessible names, labels, keyboard/focus behavior, validation announcements, dialogs, dynamic updates, contrast, and audit-tool boundaries. |
| **2.36.0** | Mutation-based test effectiveness: behavior-sensitive mutations, surviving-mutant triage, equivalent mutants, boundary operators, domain invariants, and mutation-driven test review. |
| **2.35.0** | CI test-pipeline reliability: runtime matrices, sharding, deterministic seeds, isolated services, artifact evidence, selective execution, retry policy, and trustworthy required checks. |
| **2.34.0** | Ruby/Rails/framework upgrade compatibility: supported-version matrices, deprecation budgets, framework-default transitions, dependency resolution, API compatibility, and staged upgrade rehearsals. |
| **2.33.0** | Rails boot/initialization and Zeitwerk lifecycle testing: eager loading, file-to-constant contracts, reloadable/autoload-once paths, initializer dependencies, idempotent `to_prepare`, stale references, environment-specific boot, custom paths, and engine/gem host-loader checks. |
| **2.32.0** | CLI/Rake/Rails command-entry testing: OptionParser contracts, stdin/stdout/stderr and exit status, safe Open3 subprocesses, environment isolation, Rake prerequisites/invocation state, Rails runner/boot smoke tests, destructive-task guards, file-task timestamps, package-installed executables, and command-boundary security. |
| **2.31.0** | Consolidation and quality audit: contiguous section numbering, corrected Minitest subsection labels, reconciled README history, coverage index, RSpec/Minitest boundary map, API/version verification policy, and duplicate-snippet/content checks. |
| **2.30.0** | Rails engine/plugin and reusable component contracts: dummy/host apps, mount paths, routes, namespaces, migrations/tasks, generators, middleware, assets/locales, optional dependencies, gem packaging, and host compatibility. |
| **2.29.0** | Performance/query regression: query budgets, SQL instrumentation, N+1 growth, eager loading, allocations/memory, benchmark discipline, pagination/streaming scalability, and cache effects. |
| **2.28.0** | Authorization policy regression: actor/action/resource matrices, scopes, object/field checks, tenant isolation, privilege transitions, nested resources, cache invalidation, and non-request entry points. |
| **2.27.0** | Multi-database/sharding: writer/reader roles, replica lag, read-after-write, shard routing, tenant isolation, connection restoration, read-only enforcement, and cross-database failure boundaries. |
| **2.26.0** | Migration/schema evolution: reversibility, historical data, expand/contract rollout, backfills, locks/timeouts, concurrent indexes, constraints, adapter differences, and production-scale safety. |
| **2.25.0** | Credentials/secrets/key management: encrypted credentials, environment-specific resolution, master-key isolation, secret-provider contracts, key rotation, failure handling, and redaction. |
| **2.24.0** | Active Record Encryption: encrypted round trips, deterministic query behavior, test-key isolation, key rotation, context/tenant boundaries, serialization/export/job safety, plaintext leakage, and corrupt ciphertext. |
| **2.23.0** | I18n/localization: locale policy/restoration, translation completeness, fallback/pluralization, interpolation/HTML safety, localized formats/routes, Unicode/RTL, and job/mailer propagation. |
| **2.22.0** | Action Mailer: message/header contracts, multipart content, attachments, delivery jobs/retries, callbacks/interceptors, provider failures, recipient privacy, previews, and bulk fan-out. |
| **2.21.0** | Action Mailbox/Action Text: inbound routing/MIME/security, authorization, idempotency/retries, retention/privacy, rich-text sanitization/rendering, attachments, and browser workflows. |
| **2.20.0** | Active Storage/external services: uploads, attachment lifecycle, direct uploads/signed IDs, storage isolation, variants/previews, cleanup, mirroring, provider failures, and download authorization. |
| **2.19.0** | Rails caching: cache keys/versioning, expiry, invalidation, fragment/Russian-doll caching, tenant isolation, stampedes/races, serialization, and adapter boundaries. |
| **2.18.0** | Action Cable/WebSockets: connection/channel authorization, stream/tenant isolation, broadcast contracts, ordering/duplicates, reconnect recovery, asynchronous testing, and Turbo Streams. |
| **2.17.0** | GraphQL: schema/nullability, resolver authorization, null propagation, mutation atomicity, input coercion, cursors, batching/N+1, complexity limits, subscriptions, and schema evolution. |
| **2.16.0** | API serialization edge cases: absent/null/empty values, precision, date/time, encoding, payload limits, pagination/cursors, allowlists, schema evolution, and property/round-trip checks. |
| **2.15.0** | File/upload/storage/data ingestion: multipart validation, content detection, path safety, streaming, quarantine, archive limits, CSV/JSON/XML import, atomicity, retries, idempotency, and cleanup. |
| **2.14.0** | Authentication/identity/cryptographic boundaries: JWT, refresh-token rotation/replay, OAuth/OIDC/PKCE, API keys, password reset, MFA, webhook authenticity, and key rotation. |
| **2.13.0** | Rails security/authorization: policy matrices, privilege transitions, IDOR/tenant isolation, mass assignment, sensitive data, session/token lifecycle, rate limits, and security headers. |
| **2.12.0** | Rails test isolation/lifecycle: `Current` state, exception-safe cleanup, commits/`after_commit`, time/config restoration, jobs/mail, cache namespaces, globals, and teardown failures. |
| **2.11.0** | Test-data engineering: fixture/factory strategy, deterministic data, tenant isolation, cleanup/transaction visibility, parallel namespaces, reference data, migration tests, and large datasets. |
| **2.10.0** | Distributed systems: transactional outbox/inbox, duplicate delivery, eventual consistency, retries/backoff, ambiguous outcomes, service contracts, locks/leases, and failure injection. |
| **2.9.0** | Concurrency/race conditions: independent connections, locking/isolation, parallel workers, idempotency, deadlocks/retries, stress/soak boundaries, and intermittent failures. |
| **2.8.0** | Test-suite diagnostics/maintainability: test smells, assertion quality, mocking discipline, coverage interpretation, mutation, setup coupling, reproducibility, runtime, and flaky-test governance. |
| **2.7.0** | Observability: structured logs/redaction, notifications, metrics/tracing, error reporting, audit records, health checks, and operational failures. |
| **2.6.0** | Time-dependent behavior: clock control, expiry boundaries, time zones/DST, calendar arithmetic, scheduling, cache expiry, credentials, and timestamp precision. |
| **2.5.0** | API/external-boundary contracts: JSON, GraphQL transport, HTTP clients, consumer/provider contracts, webhook authenticity/replay, Action Cable, and network isolation. |
| **2.4.0** | Rails browser/system testing: driver selection, JavaScript, Capybara synchronization, accessible selectors, multi-user sessions, uploads/downloads, diagnostics, and flaky tests. |
| **2.3.0** | Controller/request/response testing: strong parameters, callbacks/middleware, content negotiation, ETags, streaming, exception mapping, API compatibility, pagination, and idempotency. |
| **2.2.0** | Active Record lifecycle: callbacks/transactions, validation contexts, dirty tracking, nested attributes, STI/polymorphic associations, custom types, serialization, counters, and soft deletion. |
| **2.1.0** | Database/persistence testing: transactions, locking, constraints, migrations, query behavior, concurrency, multiple databases, and consistency. |
| **2.0.0** | Consumer API contracts: public API/deprecation checks, historical serialization compatibility, adapter contracts, optional dependency isolation, and release verification. |
| **1.9.0** | Distributable gem and Rails engine contracts: clean-process loading, package verification, dummy/host apps, mounts/namespaces/migrations, and compatibility matrices. |
| **1.8.0** | Test-suite architecture: reusable contract helpers, parallel execution/isolation, transactional cleanup, profiling, CI sharding/reporting, and dependency upgrades. |
| **1.7.0** | Rails feature integration: Action Cable, Active Storage, Action Mailer, Turbo Streams, GraphQL, webhooks, cache invalidation, audit records, and cross-feature tests. |
| **1.6.0** | Browser/API security: session lifecycle, token scope/revocation, OAuth state/redirect/PKCE, CORS, security headers, and end-to-end regressions. |
| **1.5.0** | Security-focused request testing: authentication/authorization, IDOR/tenant isolation, mass assignment, data exposure, uploads, CSRF, rate limits, and headers. |
| **1.4.0** | Coverage, mutation, property-based, and bounded fuzz testing with reproducible counterexamples and layered quality workflow. |
| **1.3.0** | Test review rubrics, anti-patterns, failure reproduction, isolation diagnostics, flaky-test remediation, and performance guidance. |
| **1.2.0** | Integrated the handbooks with `agentic-rails-pack` skills and documented canonical reference ownership. |
| **1.1.0** | Service/collaboration tests, Active Job, HTTP boundaries, database constraints, concurrency, idempotency, and failure recovery. |
| **1.0.0** | Initial consolidated Minitest reference assembled from the provided learning material and established testing-quality guidance. |

## Maintenance policy

- Update these existing files in place; do not create a separate handbook for every iteration.
- Search the existing guides before adding content; prefer one canonical explanation with links over repeated copies.
- Keep RSpec and Minitest APIs, syntax, lifecycle hooks, and examples separate.
- Keep shared principles framework-neutral and avoid contradictory copies.
- Verify exact APIs against installed versions and official documentation.
- Record the review date, version, and concise release summary after substantive updates.
- Keep repository-specific agent workflow and CI policy in the executable skill and focused patterns.

## Scope

RSpec and Minitest testing only. General Ruby/Rails implementation, application architecture, and domain-engineering guidance belongs in its owning documentation.


## 2.34.0 validation

- Ruby examples in both handbooks were checked with `ruby -c`; Bash/shell/YAML fences were parsed where parsers were available.
- Markdown fences, top-level section order, README links, version metadata, and the three-file ZIP contents were checked.
- These static checks do not execute application examples against the consuming Rails application's adapters or external services.


## 2.35.0 validation

- Ruby examples in both handbooks were checked with `ruby -c`; Bash/shell/YAML fences were parsed where parsers were available.
- Markdown fences, top-level section order, README links, version metadata, and the three-file ZIP contents were checked.
- These static checks do not execute application examples against the consuming Rails application's adapters or external services.


## 2.36.0 validation

- Ruby examples in both handbooks were checked with `ruby -c`; Bash/shell/YAML fences were parsed where parsers were available.
- Markdown fences, top-level section order, README links, version metadata, and the three-file ZIP contents were checked.
- These static checks do not execute application examples against the consuming Rails application's adapters or external services.


## 2.37.0 validation

- Ruby examples in both handbooks were checked with `ruby -c`; Bash/shell/YAML fences were parsed where parsers were available.
- Markdown fences, top-level section order, README links, version metadata, and the three-file ZIP contents were checked.
- These static checks do not execute application examples against the consuming Rails application's adapters or external services.


## 2.38.0 validation

- Ruby examples in both handbooks were checked with `ruby -c`; Bash/shell/YAML fences were parsed where parsers were available.
- Markdown fences, top-level section order, README links, version metadata, and the three-file ZIP contents were checked.
- These static checks do not execute application examples against the consuming Rails application's adapters or external services.








## 2.39.0 validation

- RSpec: 150 Ruby fenced examples passed `ruby -c`; Minitest: 146 Ruby fenced examples passed `ruby -c`.
- Top-level numbering and numbered subsection-parent alignment were checked.
- Markdown fences, README local anchors, and current-version metadata were checked.
- Bash/shell and YAML examples were parsed with local tools where applicable.
- The release archive contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passed ZIP integrity verification.
- These are static documentation checks; runtime behavior remains subject to verification in the consuming application's locked Rails, RSpec, Minitest, database, and external-adapter environment.
## 2.40.0 validation

- RSpec: 151 Ruby fenced examples passed `ruby -c`; Minitest: 147 Ruby fenced examples passed `ruby -c`.
- Top-level numbering and numbered subsection-parent alignment were checked.
- Markdown fences, README local anchors, and current-version metadata were checked.
- Bash/shell and YAML examples were parsed with local tools where applicable.
- The release archive contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passed ZIP integrity verification.
- These are static documentation checks; runtime behavior remains subject to verification in the consuming application's locked Rails, RSpec, Minitest, database, and external-adapter environment.
## 2.41.0 validation

- RSpec: 152 Ruby fenced examples passed `ruby -c`; Minitest: 148 Ruby fenced examples passed `ruby -c`.
- Top-level numbering and numbered subsection-parent alignment were checked.
- Markdown fences, README local anchors, and current-version metadata were checked.
- Bash/shell and YAML examples were parsed with local tools where applicable.
- The release archive contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passed ZIP integrity verification.
- These are static documentation checks; runtime behavior remains subject to verification in the consuming application's locked Rails, RSpec, Minitest, database, and external-adapter environment.
## 2.42.0 validation

- RSpec: 152 Ruby fenced examples passed `ruby -c`; Minitest: 148 Ruby fenced examples passed `ruby -c`.
- The reusable Minitest contract-module example ran under Minitest 5.20.0: 2 tests, 2 assertions, 0 failures. RSpec runtime execution was not available because RSpec Core is not installed in this validation environment.
- Top-level numbering and numbered subsection-parent alignment were checked.
- Markdown fences, README local anchors, and current-version metadata were checked.
- Bash/shell and YAML examples were parsed with local tools where applicable.
- The release archive contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passed ZIP integrity verification.
- These are static documentation checks; runtime behavior remains subject to verification in the consuming application's locked Rails, RSpec, Minitest, database, and external-adapter environment.

## 2.51.0 validation

- Semantic review covered lifecycle, collaboration, retries, database transaction/concurrency, parallelism, flaky-test policy, and cross-handbook framework boundaries.
- Corrected the RSpec verifying-double sample to avoid declaring the same method both as a constructor stub and a separate expectation.
- RSpec: 161 Ruby fenced examples passed `ruby -c`; Minitest: 148 Ruby fenced examples passed `ruby -c`.
- Top-level section numbering, numbered subsection-parent alignment, Markdown fences, framework-specific code boundaries, README local anchors, release metadata, and the three-file ZIP contents/integrity were checked.
- Minitest mock-verification API smoke check passed under the installed Minitest 5.20.0. These checks do not execute the complete handbooks in a consuming Rails application or certify database/browser/adapter behavior.

## 2.50.0 validation

- Reconciled 11 supplied sources into the source-to-document coverage matrix and aligned source provenance in both handbooks.
- Verified that each source is categorized as RSpec, Minitest, framework-neutral, historical, or non-contributing; no new rule was inferred from sources without framework-level testing material.
- RSpec: 161 Ruby fenced examples passed `ruby -c`; Minitest: 148 Ruby fenced examples passed `ruby -c`.
- Top-level section numbering, Markdown fences, README handbook-section anchors, release metadata, and the three-file ZIP contents/integrity were checked.
- These are static documentation checks; they do not execute examples in a consuming application or certify database/browser/adapter runtime behavior.

## 2.49.0 validation

- Directly reviewed both pages of *Ruby - Code Reasoning & Benchmark*; treated it as a role description, not a testing or benchmark specification.
- Confirmed that edge-case/regression coverage and separated, repeatable benchmark practices already exist in both handbooks; no duplicate rule or example was added.
- RSpec and Minitest Ruby fenced examples were independently syntax-checked with `ruby -c`.
- Section numbering, Markdown fences, README handbook-section anchors, release metadata, and the three-file ZIP contents/integrity were checked.
- These are static documentation checks; no consuming Rails application, benchmark workload, or external adapter runtime was exercised.

## 2.48.0 validation

- Reviewed the supplied three-page *Design Patterns in Ruby* catalogue; the extracted entries contain pattern descriptions and article/code links, not testing-framework material.
- No RSpec or Minitest rule/example was added from this source; source traceability and the testing-only scope boundary were updated.
- RSpec and Minitest Ruby fenced examples were independently syntax-checked with `ruby -c`.
- Section numbering, Markdown fences, README local links, release metadata, and the three-file ZIP contents/integrity were checked.
- These are static documentation checks; no consuming Rails application or external adapter runtime was exercised.

## 2.47.0 validation

- Reviewed *Practical Object-Oriented Design*, Second Edition, Chapter 9, printed pages 193–244 (PDF pages 216–267); extracted only RSpec/Minitest testing practices.
- RSpec and Minitest Ruby fenced examples were independently syntax-checked with `ruby -c`.
- Top-level section numbering, numbered subsection-parent alignment, Markdown fences, README local anchors, and version metadata were checked.
- The release archive contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passes ZIP integrity verification.
- These are static documentation checks; runtime behavior remains subject to verification in the consuming application and its locked RSpec, Minitest, Rails, database, and external-adapter environment.

## 2.46.0 validation

- Directly reviewed *The RSpec Book* (2009 beta printing), Chapters 10–15 and selected historical Rails controller examples in Chapter 23.
- Confirmed its RSpec 1-era APIs are historical; no RSpec 1 syntax or obsolete controller/view patterns were adopted.
- Added current-version guidance for nested-group setup, helper `include`/`extend`, and built-in-first formatter use; Minitest practices were not changed by this source.

## 2.45.0 validation

- Directly reviewed *Effective Testing with RSpec 3* (2017), Chapters 1–15.
- Added narrowly scoped lifecycle, matcher, test-double, verifying-constant, metadata selection, failure-rerun, and pending/skip guidance after comparing with the existing handbook.
- Version-sensitive examples were checked against RSpec Core, Expectations, and Mocks 3.13 documentation.

## 2.44.0 validation

- Directly reviewed *The Well-Grounded Rubyist*, 2nd edition, Chapter 15.5, PDF pages 689–693, including MiniTest autorun, setup lifecycle, assertions, runner seed output, and failure/error/skip reporting.
- Confirmed those concepts are already covered by the Minitest guide; documented the historical `MiniTest::Unit::TestCase` spelling as non-normative.
- Preserved the framework boundary: this source review adds no RSpec API guidance.

## 2.43.0 validation

- Directly reviewed *Programming Ruby 3.3*, Chapter 13, PDF pages 95–102, including its Minitest setup, mock-object, test-runner, and RSpec-comparison pages.
- Confirmed the source-derived practices were already present in the handbooks; changed provenance and release metadata only.
- RSpec and Minitest Ruby fenced examples were syntax-checked independently with `ruby -c`; Markdown fences, heading numbering, source-page references, README links, version metadata, and the three-file ZIP contents were checked.
- These are static documentation checks; runtime behavior remains subject to verification in the consuming application and its locked dependencies.




## Final release review — 2.65.0

- RSpec/Minitest headers, README current-release metadata, both handbook change logs, and release history agree on 2.65.0.
- Re-ran the API-shaped RSpec fence classifier over 161 Ruby blocks; regression checks passed 7/7. Corrected lanes: 32 Core/Ruby-only, 37 Rails/Active Support/I18n, 73 persistence/factory, 10 browser/system, 6 external tooling/Appraisal, and 3 process/filesystem/CLI.
- Reviewed all 37 Rails-lane fences. Corrected the `after_commit` example's required commit-capable test lane, `have_received` stub lifecycle in the cache example, isolated cache-store requirement, explicit standard-library requires, and secret-safe key comparison.
- RSpec and Minitest Ruby examples passed `ruby -c`: 161/161 and 148/148 respectively. RSpec runtime execution remains 0/161 because RSpec/Rails gems are unavailable and DNS cannot resolve `rubygems.org`.
- Minitest guidance/examples are unchanged; only shared release metadata was synchronized. Minitest 6.1.0 / `minitest-mock` 5.27.0 runtime remains open.
- The v2.65.0 reading ZIP contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md`; archive integrity and byte-for-byte comparisons were checked after packaging.

## Final release review — 2.64.0

- RSpec/Minitest headers, README current-release metadata, both handbook change logs, and release-history metadata agree on 2.64.0.
- Re-ran the ordered lexical classifier across all 161 RSpec fences with an RSpec Rails matcher rule for `have_http_status`. Corrected lanes: 31 Core/Ruby-only, 40 Rails/Active Support, 73 persistence/factory, 10 browser/system, 4 external tooling/Appraisal, and 3 process/filesystem/CLI.
- Reviewed eight RSpec Core configuration/DSL snippets against RSpec 3.13 Core/Mocks public API references. Fourteen remaining Core configuration/expectation/helper fragments passed individual Ruby syntax checks.
- Corrected the missing `require "timeout"` in fence 12 after a Ruby 3.3.8 probe demonstrated `Timeout::Error` is undefined before loading the standard library. The updated example was syntax-checked; its RSpec mocks are not runtime-verified.
- A fresh isolated RSpec 3.13.2 install failed because DNS could not resolve `rubygems.org`; no RSpec examples are claimed as runtime-executed. Full current-handbook RSpec execution remains 0/161.
- Minitest guidance/examples are unchanged; only release metadata was synchronized. Minitest 6.1.0 / `minitest-mock` 5.27.0 runtime remains open.
- The v2.64.0 reading ZIP contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md`; integrity and byte-for-byte comparisons were checked after packaging.

## Final release review — 2.63.0

- Canonical RSpec/Minitest version headers, README current-release metadata, both handbook change logs, and release-history metadata agree on 2.63.0.
- Re-ran the ordered lexical classifier against all 161 RSpec fences. It now recognizes both `active_support` and `ActiveSupport`; fences 70 and 71 are correctly routed to Rails/Active Support. Final lane counts: 32 Core/Ruby-only, 39 Rails/Active Support, 73 persistence/factory, 10 browser/system, 4 external tooling/Appraisal, and 3 process/filesystem/CLI.
- Audited 19 RSpec spec blocks (17 Core candidates and two Rails/Active Support examples). All 19 passed Ruby 3.3.8 syntax checks. Three candidate spec files are prepared with only their exact required standard-library or companion-fence setup.
- The prepared examples have not run under RSpec: the isolated `rspec` 3.13.2 installation failed because DNS could not resolve `rubygems.org`. Current handbook RSpec runtime remains at 0/161 fences; the 19-block dependency audit is static/readiness evidence only.
- All current RSpec (161) and Minitest (148) Ruby fences pass `ruby -c`; this confirms syntax, not framework behavior. Minitest 6.1.0 / `minitest-mock` 5.27.0 runtime remains open.
- Minitest guidance and examples are unchanged in this shared release; only release metadata was synchronized.
- The v2.63.0 reading ZIP contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md`; integrity and byte-for-byte comparisons are verified after packaging.

## Final release review — 2.62.0

- Canonical RSpec/Minitest version headers, README current-release metadata, both handbook change logs, and release-history metadata agree on 2.62.0.
- Re-ran Ruby syntax checks: 161/161 RSpec and 148/148 Minitest fences passed under Ruby 3.3.8, with 0 syntax errors.
- The refined ordered lexical classifier accounts for all 161 RSpec fences: 33 Core/Ruby-only candidates, 37 Rails/Active Support, 73 persistence/factory, 10 browser/system, 4 external tooling/Appraisal, and 4 process/filesystem/CLI.
- The exact source fences for `wait_until` and `Discount` passed 8 plain-Ruby behavior probes. RSpec was not loaded, and no RSpec examples are counted as runtime-executed.
- A fresh isolated install of RSpec 3.13.2 failed because DNS could not resolve `rubygems.org`; `require "rspec/core"` raises `LoadError`. Current handbook RSpec execution remains blocked. Minitest 6.1.0 / `minitest-mock` 5.27.0 is also not runtime-verified.
- No RSpec/Minitest semantic guidance was changed beyond clarifying the corrected RSpec execution routing and shared release metadata.
- The v2.62.0 release ZIP contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md`; integrity and byte-for-byte checks are run after packaging.

## Final release review — 2.61.0

- Canonical RSpec/Minitest version headers, README current-release metadata, both handbook change logs, and the release-history entry agree on 2.61.0.
- Rechecked all 161 RSpec Ruby fences under Ruby 3.3.8: 161 syntax checks passed, 0 errors. The first-pass dependency triage accounts for all 161 fences and explicitly states that lexical candidates are not runtime claims.
- Reviewed successful pack CI run #2476 logs for Ruby 3.2, 3.3, and 3.4: each reported 1,105 RSpec pack-suite examples, 0 failures, 6 pending; each separately reported 3 curated handbook examples, 0 failures. Neither result is counted as execution of the current 161 RSpec fences.
- RSpec 3.13.2 installation remains blocked by DNS resolution failure for `rubygems.org`. Current handbook-fence runtime, Rails/RSpec Rails app execution, database/queue/cache/storage/mail/browser adapters, and Minitest 6.1 remain open.
- No Minitest examples or API guidance changed in this shared release; Minitest 6.1.0/minitest-mock 5.27.0 runtime remains unexecuted.
- The v2.61.0 release archive contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md`; ZIP integrity and byte-for-byte copy checks are performed after packaging.

## Final release review — 2.60.0

- Canonical RSpec/Minitest version headers, README current-release metadata, both handbook change logs, and the release-history entry agree on 2.60.0.
- Added companion-pack Rails 8.0 / `rspec-rails` 8.0 evidence: six pattern examples (15 examples, 0 failures) and a separate request-contract reference (4 examples), with recorded mutation tests that failed as intended.
- Kept this app-executed evidence separate from the current handbook's 161 RSpec Ruby fences, the RSpec 3.13.7 standalone CI smoke spec, and the 12-example static-only Rails fixture gate.
- Local RSpec 3.13 runtime remains blocked: the meta-gem is absent, installation failed at RubyGems DNS resolution, and no consumer Rails app/lockfile is available in this container.
- All 161 RSpec and 148 Minitest current Ruby fences remain subject to the syntax-only audit unless separately identified as executed; Minitest 6.1.0 runtime is still blocked.
- The v2.60.0 release archive contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and is verified for ZIP integrity and byte-for-byte copy consistency.

## Final release review — 2.59.0

- Canonical RSpec/Minitest version headers, README current-release metadata, both handbook change logs, and the release-history entry agree on 2.59.0.
- Reviewed the current public pack branch, exact RSpec lockfile, reusable CI workflow, handbook example execution script, handbook static validator, and successful run #2476 job logs.
- Confirmed the available runtime evidence: RSpec 3.13.7 runs the separate curated slug-normalizer spec (3 examples, 0 failures) in each Ruby 3.2/3.3/3.4 matrix job. The documentation validator checks Ruby syntax only and inspected the pack's 2.47.0 handbook snapshot (152 RSpec / 148 Minitest fences).
- Rechecked all 161 current RSpec and 148 Minitest fences under Ruby 3.3.8: 309 syntax checks, 0 errors. Both guides retain contiguous section numbering (73 / 74), no duplicate Ruby fences, and no cross-framework API leaks.
- The current RSpec executable examples contain no RSpec 1-era `should` expectations, `should_receive`, `stub!`, `mock_model`, `stub_model`, or `Spec::Runner` APIs. Historical mentions are explanatory only.
- No RSpec runtime claim is made for the current handbooks: the RSpec gems are not installed/cached in this environment. Bundler 2.5.22 is installed, but its executable is not on `PATH`. Minitest 6.1.0 runtime and consuming Rails adapter certification also remain open.
- The release archive contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md`; ZIP integrity and byte-for-byte release-copy checks pass.

## Final release review — 2.58.0

- Current RSpec and Minitest headers, README metadata, handbook change logs, and release-history entry agree on 2.58.0.
- Audited upstream Minitest v6.1.0 and minitest-mock v5.27.0 sources; fixed two advanced examples missing the explicit `require "minitest/mock"` dependency, and added `require "stringio"` where used.
- Executed both corrected advanced snippets under Minitest 5.20.0: 2 tests, 4 assertions, 0 failures/errors/skips. This verifies the examples with the available Minitest 5 runtime, not Minitest 6 runtime behavior.
- Minitest 6.1.0 and minitest-mock 5.27.0 remain unexecuted because no local gems/cache are present and RubyGems DNS/network access fails. RSpec 3.13 local runtime and consuming Rails adapter tests also remain open.
- All 161 RSpec and 148 Minitest Ruby fences pass `ruby -c`; section numbering, README anchors, framework boundaries, duplicate-block checks, and three-file ZIP integrity are checked below by the release validation run.

- Current RSpec and Minitest headers, README metadata, handbook change logs, and release-history entry agree on 2.57.0.
- Ran an expanded Minitest 5.20.0 runtime probe: 10 tests, 28 assertions, 0 failures, 0 errors, and 0 skips.
- All 161 RSpec and 148 Minitest Ruby fences passed `ruby -c`; top-level sections remain contiguous at 73 and 74; all 38 README handbook links resolve; no framework-boundary leaks or duplicate Ruby blocks were found.
- The RSpec runtime gap remains explicit: the environment has no RSpec gems or local cache, and RubyGems DNS/network access is unavailable. Earlier pack CI only executed a curated example against the v2.47.0 embedded handbook snapshot.
- Minitest 6.1, `minitest-mock` 5.27.0, and downstream Rails integrations were not runtime-executed. A consumer Rails application and lockfile are still required for adapter certification.
- The three-file ZIP contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passes integrity and byte-for-byte release-copy checks.

## Final release review — 2.56.0

- Current handbook headers, README current-release metadata, both handbook change logs, and release history agree on 2.56.0.
- Reviewed the successful pack CI run #2476 and its Ruby 3.2/3.3/3.4 job logs; recorded exact curated example counts and Minitest versions.
- Ran the focused local Minitest 5.20.0 probe: 6 tests, 9 assertions, 0 failures/errors/skips; it covers contract-module behavior, mock verification, exception-safe stub restoration, lifecycle hooks, and the Spec expectation wrapper.
- Syntax-checked all 161 RSpec and 148 Minitest Ruby fences with `ruby -c`; scanned executable Minitest fences for the documented Minitest 6 removed APIs with no matches.
- Explicitly scoped CI evidence to the pack's v2.47.0 embedded handbook snapshot and two curated executable examples; it is not a run of all current 2.56.0 handbook examples.
- Confirmed the Minitest 6.1 fixture's verifier uses static checks for test code rather than executing a Rails application; no Minitest 6 runtime claim is made.
- Full consuming Rails integration remains open: no downstream app, lockfile, Rails boot, database adapter, queue adapter, storage service, or browser driver was tested.

## Final release review — 2.54.0

- Canonical handbook headers, README current-release metadata, both handbook change logs, and release history agree on 2.54.0.
- RSpec and Minitest fenced Ruby examples were syntax-checked independently; sections remain contiguous and framework-specific.
- The 38 README links to handbook headings resolve; the three-file ZIP contains exactly the maintained Markdown files and passes archive integrity verification.
- Minitest 5.20.0 runtime smoke passed (8 tests / 14 assertions). RSpec 3.13 and Minitest 6.1 runtime gates remain open because gem installation is blocked by DNS/network access. Full Rails integration remains open pending a consuming Rails application and lockfile.

## Final release review — 2.53.0

- Canonical handbook headers, README current-release metadata, both handbook change logs, and the release-history entry agree on 2.53.0.
- RSpec and Minitest fenced Ruby examples parse independently; the guides remain framework-separated, contain no duplicated Ruby blocks, and retain contiguous numbered sections.
- The README's 38 links to handbook section anchors resolve. The two references to `../../skills/` and `../../patterns/` intentionally point to companion directories in a full `agentic-rails-pack` checkout; those directories are not part of this three-file standalone archive.
- The release ZIP contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md`; archive integrity and byte-for-byte release-copy checks pass.
- Documentation package review is complete. Runtime release gates for RSpec, Minitest 6, and the consuming Rails adapters remain open because the necessary gems/application/lockfile were unavailable here.

## 2.53.0 validation

- Runtime environment: Ruby 3.3.8; Minitest 5.20.0. Focused smoke suite: 7 tests, 12 assertions, 0 failures, 0 errors, 0 skips.
- The Minitest smoke suite exercised role-contract module inclusion, mock call verification, scoped stubbing and restoration on success/failure, per-test setup/teardown, and Minitest::Spec expectations.
- RSpec could not be installed or executed: no RSpec gem is installed. The Bundler 2.5.22 gem is present, but the `bundle` executable is not on `PATH`; DNS/network access to `rubygems.org` failed. All RSpec examples remain syntax-checked only.
- No consuming Rails app or lockfile was available. Rails/RSpec Rails, database, storage, queue, browser/system, and adapter integrations were not runtime-tested. Minitest 6.1.0 was not installed and is not covered by the Minitest 5.20.0 smoke results.
- Static handbook checks and the rebuilt three-file ZIP were revalidated; details are reported with the release artifact.

## 2.52.0 validation

- RSpec: all 161 fenced Ruby examples passed `ruby -c`; Minitest: all 148 fenced Ruby examples passed `ruby -c`.
- RSpec and Minitest top-level sections remain contiguous at 73 and 74 respectively; Markdown fences and numbered sections were checked.
- No identical Ruby code blocks were found within either handbook; the framework-boundary scan found no RSpec APIs in Minitest examples and no Minitest test APIs in RSpec examples.
- The Minitest 6 removed-API scan found no executable examples using `MiniTest::Unit::TestCase`, `assert_send`, the old `Runnable#test_order` name, `ENV["N"]`, `assert_equal(nil, ...)`, or `assert_same(nil, ...)`.
- All 38 README links to handbook headings resolve; README and both handbook version headers agree on 2.52.0.
- Focused Minitest smoke check on the locally installed Minitest 5.20.0 passed: 5 tests, 6 assertions, 0 failures, 0 errors, 0 skips. Minitest 6.1.0 was reviewed from upstream docs but not installed/executed here.
- No RSpec gem, Rails, or `rspec-rails` is installed in this validation environment; RSpec runtime and Rails adapter integration were therefore not executed. The pack lockfile contains no Rails, `rspec-rails`, Minitest, or `minitest-mock` dependency.
- The release ZIP contains exactly `README.md`, `RSPEC.md`, and `MINITEST.md` and passes archive integrity verification.
- These are static documentation checks plus one isolated Minitest 5.20.0 smoke test; they do not certify a consuming Rails application's DB, queue, storage, browser, or external adapter behavior.


## 2.55.0 validation

- Audited pack CI run #2476 at commit `773c5168dcd3f0c3d74de5e7fa6e037937d6d324`: RSpec 3 curated examples passed 3/3 and Minitest curated examples passed 3/3 with 3 assertions on each Ruby matrix job (3.2, 3.3, 3.4).
- Minitest versions in those CI jobs: 5.25.1 / 5.20.0 / 5.25.4. These results supplement, but do not replace, local v2.54.0 syntax checks and Minitest 5.20.0 smoke tests.
- CI's handbook validator reported its checked-in snapshot as v2.47.0 (152 RSpec / 148 Minitest Ruby blocks). It did not validate all v2.55.0 snippets; that release contained 161 / 148 Ruby code blocks, all syntax-checked locally at the time.
- The separate Rails fixture gate's 12 RSpec control examples passed, but its verifier states that Rails test files are static checks because the Rails runtime is not provisioned. The Minitest 6.1.0 fixture and `minitest-mock` dependency policy were not runtime-executed.
- Local environment remains Ruby 3.3.8 / Minitest 5.20.0; local Minitest 5 smoke test passed 8 tests / 14 assertions. RSpec 3.13 and Minitest 6.1 could not be installed locally because DNS could not resolve `rubygems.org`.
- No downstream Rails application or its `Gemfile.lock` was available. Rails/RSpec Rails, database/storage/queue, browser/system, and adapter integration remain unverified.

## 2.54.0 validation

- Runtime environment: Ruby 3.3.8, Minitest 5.20.0, and Bundler gem 2.5.22; the `bundle` executable is not on `PATH`.
- Minitest smoke: 8 tests, 14 assertions, 0 failures, 0 errors, 0 skips.
- RSpec 3.13.2, Minitest 6.1.0, and `minitest-mock` installation attempts all failed because DNS could not resolve `rubygems.org`; those runtime checks were not executed.
- RSpec: 161 fenced Ruby examples passed `ruby -c`; Minitest: 148 fenced Ruby examples passed `ruby -c`; zero syntax errors.
- Numbered sections are contiguous (73 RSpec / 74 Minitest), Markdown fences are balanced, and framework-boundary scans found no cross-framework test API examples.
- All 38 README handbook heading links resolve. The release ZIP contains exactly three Markdown files and passes archive integrity verification.
- No consuming Rails app or lockfile was available; Rails/RSpec Rails, database, storage, queue, browser/system, and external adapter integration checks remain unexecuted.

The standalone documentation archive includes `docs/testing/examples/`, `scripts/execute_testing_handbook_examples.rb`, and `spec/testing_handbook_examples/slug_normalizer_spec.rb` for local execution.
