# Browser/system RSpec audit — v2.77.0

**Review date:** 2026-12-28  
**Canonical source:** `RSPEC.md` v2.77.0  
**Scope:** eight browser/system fences: 58–64 and 158  
**Audit type:** source/API review, documentation regression tests, Ruby syntax, source hashes, and packaged clean-extraction verification. This is not browser or RSpec runtime execution.

## Summary

The browser/system lane now has explicit host assumptions, distinct browser-session semantics, database visibility requirements for system-server requests, a safe Active Storage Disk-service cleanup policy, and one screenshot capture owner.

| Fence | Subject | Result |
|---:|---|---|
| 58 | Checkout flow | Added explicit note that the sign-in helper, factories, routes and UI controls belong to the consuming app. |
| 59 | Driver selection | Reviewed `driven_by`, `:rack_test`, `:selenium_chrome_headless`, and `js: true` mapping. Keep versions and driver registration aligned with the consuming application's RSpec Rails/Capybara lockfile. |
| 60 | Synchronization | Retained condition-based Capybara matchers; no fixed sleep added. |
| 61 | Validation selector | Retained `have_css('[role="alert"]', text: ...)`, avoiding a non-base matcher assumption. |
| 62 | Multi-user workflow | Clarified named sessions represent separate cookie/session identities and switch sequentially. They do not create concurrent users/threads. Added committed-state visibility requirement for server-side reload assertions. |
| 63 | Profile upload | Added explicit suite-level cleanup requirements for a test-owned local Active Storage Disk root, with a distinct root per parallel worker. |
| 64 | Failure screenshot | Removed redundant custom `after(:each)` capture hook. Configures `Capybara.save_path`; current RSpec Rails system integration wraps Rails system teardown, and Rails `before_teardown` calls `take_failed_screenshot`. |
| 158 | Accessible sign-in controls | Existing `rails_helper` load, `have_field` and accessible page structure retained. |

## Important findings

### 1. Named sessions do not imply concurrent execution

Capybara's documented `Capybara.using_session(name) { ... }` switches to a named browser session and restores the previous one when the block exits. `current_driver` and `session_name` are thread-specific. The handbook example runs buyer, admin, and buyer visits sequentially inside one example. It proves session/cookie isolation and visibility of a persisted state transition; it is not a concurrency test.

When the app server must read a state change made during a browser workflow, the test database strategy must make that committed state visible to the server. This depends on the configured driver, Rails test transaction behavior, and whether the app server uses another thread/process or connection. The handbook now states this requirement instead of implying that separate cookies alone prove committed visibility.

### 2. System upload cleanup must account for storage bytes

Rails' Testing Guide notes that Active Storage files written during integration/system tests are not necessarily removed when database transactions roll back. A safe strategy is a test-owned local Disk service root with suite-level deletion of that exact root; give each parallel worker a distinct subdirectory/root and clean each named service that tests write to. Do not remove a shared/default storage root or rely on attachment row rollback to remove bytes.

The browser upload example now points to the shared storage cleanup policy in §50.2 and §51. No per-example `purge` was added because invoking storage deletion inside test transactions and against non-local services is not a safe universal cleanup recommendation.

### 3. RSpec Rails already wires failure screenshot teardown

The current `rspec-rails` system example group includes Rails' `SetupAndTeardown` and `ScreenshotHelper`. Its around hook calls Rails' original teardown; Rails `SetupAndTeardown#before_teardown` invokes `take_failed_screenshot`. Therefore, a second global RSpec `after(:each, type: :system)` hook that calls `page.save_screenshot` can create duplicate screenshots. Fence 64 now configures `Capybara.save_path` and creates the directory once in the Rails test bootstrap. A custom hook is only appropriate where the built-in capture is deliberately disabled and has one clear owner.

### 4. Driver and selector assumptions

- Capybara documents `:rack_test` as the fast non-JavaScript driver and pre-registers `:selenium_chrome_headless`; Selenium requires the `selenium-webdriver` gem plus compatible browser/driver software.
- RSpec Rails system example groups expose `driven_by` and delegate to `ActionDispatch::SystemTestCase.driven_by`. Confirm this integration exists in the exact `rspec-rails` version locked by the consuming app.
- Condition-based matchers and accessible labels/roles remain preferred over fixed sleeps and CSS implementation details.
- `have_css`, `have_field`, `have_button`, and `have_current_path` are the relevant stable matcher choices for the snippets reviewed.

## Regression test evidence

The documentation contract test was first run against the pre-change text (RED): **4 failures / 1 pass**. After updating the handbook (GREEN): **5/5 passed**. It checks the screenshot setup, Active Storage cleanup guidance, sequential named-session semantics, host ownership of the sign-in helper, and driver compatibility notes.

The extraction/verification package additionally checks:

- the canonical document still contains 161 Ruby fences;
- the eight browser/system IDs are exactly `[58, 59, 60, 61, 62, 63, 64, 158]`;
- all eight extracted source snapshots match their SHA-256 entries;
- all eight Ruby snippets pass `ruby -c` under Ruby 3.3.8;
- the documentation regression suite passes from a clean package extraction.

## Upstream references inspected

- [Capybara README — driver selection](https://github.com/teamcapybara/capybara/blob/master/README.md#selecting-the-driver) — registered drivers, rack-test limitations and JavaScript driver selection.
- [Capybara README — named sessions](https://github.com/teamcapybara/capybara/blob/master/README.md#using-sessions) — `Capybara.using_session` behavior and session restoration.
- [Capybara session API](https://github.com/teamcapybara/capybara/blob/master/lib/capybara/session.rb) — screenshot support.
- [RSpec Rails system example group](https://github.com/rspec/rspec-rails/blob/main/lib/rspec/rails/example/system_example_group.rb) — system group lifecycle, `driven_by`, and teardown integration.
- [Rails system-test setup and teardown](https://github.com/rails/rails/blob/main/actionpack/lib/action_dispatch/system_testing/test_helpers/setup_and_teardown.rb) — `before_teardown` calls `take_failed_screenshot`.
- [Rails screenshot helper](https://github.com/rails/rails/blob/main/actionpack/lib/action_dispatch/system_testing/test_helpers/screenshot_helper.rb) — built-in failure screenshot behavior and screenshot path.
- [Rails Testing Guide — Active Storage test files](https://guides.rubyonrails.org/testing.html#testing-file-uploads) — storage-root isolation and cleanup for test uploads.

These are upstream source references inspected on 2026-12-28. The target consumer's lockfile remains the authority; this audit does not establish compatibility with an unspecified Rails/RSpec Rails/Capybara version.

## Runtime limitations

The environment has Ruby 3.3.8 but no RSpec, Rails, RSpec Rails, Capybara, or Selenium WebDriver gems. Chrome/ChromeDriver are also not available as a configured browser test environment. The prepared RSpec runner still stops at `bundle check` because the six pinned RSpec gems are missing and package-source DNS resolution fails. Current handbook RSpec runtime remains **0/161**. No browser, Rails, or adapter runtime execution is claimed.
