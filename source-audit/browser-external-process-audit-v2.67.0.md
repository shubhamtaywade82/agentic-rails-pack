# Browser, external-tooling, and process/CLI audit — v2.67.0

**Review date:** 2026-12-26  
**Runtime:** Ruby 3.3.8; Rake 13.2.1  
**Source:** canonical `RSPEC.md`, 161 Ruby fences  
**Audit type:** dependency routing, public API/source review, syntax validation, and one isolated Rake API probe. This is not a full RSpec, Rails, browser, or adapter runtime run.

## Result summary

The audit completed the remaining non-Core primary-lane source review for v2.67.0. It reviewed eight genuine browser/system examples, six external dependency/tooling examples, and three process/filesystem/CLI examples. The classifier's previous `within(` substring false positives for RSpec's `be_within` and `a_value_within` were removed; its regression suite passes 11/11.

| Primary execution lane | Fences | Current dependency disposition |
|---|---:|---|
| RSpec Core / Ruby-only candidate | 34 | Remaining Core/API/runtime batch |
| Rails / Active Support / I18n | 38 | Requires Rails/host app |
| Persistence / factory | 72 | Requires models/factories/database |
| Browser / system | 8 | Requires Rails system test + Capybara + driver |
| External gems / tooling / Appraisal | 6 | Requires named test/tool dependencies |
| Process / filesystem / CLI | 3 | Requires consumer package/command classes for two examples; Rake API smoke possible |
| **Total** | **161** | Mutually exclusive primary routing |

The classifier is a dependency-routing aid based on API-shaped lexical markers. It does not resolve transitive dependencies or prove that a block is executable.

## Browser/system examples

The genuine browser/system fences are **58–64 and 158**. Fences 8 and 9, previously misrouted because the pattern matched the substring `within(` inside RSpec matcher names, are now correctly classified as Core.

| Fence | Review / correction | Remaining host assumptions |
|---:|---|---|
| 58 | Checkout journey retained as an application-owned system example. | User/product factories, sign-in helper, routes, cart/checkout UI, and order association. |
| 59 | Driver setup retained with `:rack_test` for non-JS tests and `:selenium_chrome_headless` for JS tests. | Capybara/Selenium bundle, Chrome/browser driver binaries, and CI configuration mapping `js: true` to the JS driver. |
| 60 | Retained condition-based synchronization; no fixed sleep. | Page's results UI and async response contract. |
| 61 | Replaced unsupported base-Capybara `have_role` matcher with built-in `have_css('[role="alert"]', text: ...)`. | Form validation response and alert markup. |
| 62 | Promoted a partial fragment into a complete system spec with `rails_helper`, buyer/admin/order setup, and named browser sessions via `Capybara.using_session`. | `:admin` trait, `sign_in`, order/admin routes, approval persistence, and host authorization policy. |
| 63 | Promoted a partial fragment into a complete system spec with `rails_helper`, user setup, sign-in, edit-page navigation, fixture existence assertion, upload, and persisted attachment assertion. | Profile route, sign-in helper, fixture file, `avatar` attachment, labels/buttons, and isolated test storage. |
| 64 | Added `require "fileutils"` and screenshot-directory creation before saving. | Rails root, Capybara driver screenshot support; avoid persisting screenshots with secrets/PII. |
| 158 | Added `require "rails_helper"`; replaced unsupported `have_label` matcher with built-in `have_field`. | Sign-in route/form and page structure. |

Capybara documents named sessions and a `:selenium_chrome_headless` driver; the Selenium driver requires `selenium-webdriver` plus compatible browser/driver software. RSpec Rails defines system specs as wrappers around Rails system tests and recommends the `type: :system` boundary for browser behavior. Sources: [Capybara README](https://github.com/teamcapybara/capybara/blob/master/README.md), [Capybara RSpec matcher API](https://rubydoc.info/github/teamcapybara/capybara/master/Capybara/RSpecMatchers), [RSpec Rails supported spec types](https://github.com/rspec/rspec-rails#what-tests-should-i-write), and [Rails system testing guide](https://guides.rubyonrails.org/testing.html#system-testing).

## External dependency/tooling examples

The external-tool lane contains fences **21, 24, 25, 48, 67, and 97**.

| Fence | Dependency / correction | Remaining host assumptions |
|---:|---|---|
| 21 | WebMock RSpec integration explicitly required. Stub shape retained. | Real `TaxServiceClient` adapter and response mapping. |
| 24 | SimpleCov branch coverage configuration uses `enable_coverage :branch`; keep `SimpleCov.start` in early centralized test bootstrap before app code loads. | SimpleCov installed version and suite-level bootstrap. |
| 25 | PropCheck RSpec `forall` and `printable_string` generator usage source-reviewed. | PropCheck installed version, host `Slugger`, bounded run count/seed policy. |
| 48 | Invalid angle-bracket placeholder constraints replaced with valid illustrative requirements `~> 7.2` and `~> 8.1`. | Replace these examples with actual supported dependency lines; Appraisal definitions belong in the root `Appraisals` file and need generated Gemfiles/lockfiles. |
| 67 | Added `require "webmock/rspec"` and `require "json"` for request stubs, matchers, and JSON serialization. | Real `PartnerClient`, exact request format, and explicit network policy. |
| 97 | Added `require "rails_helper"` and `require "graphql"` to the actual `ApiSchema` fence. | Host schema, Rails boot/config, GraphQL-Ruby locked version and schema type contract. |

Sources: [WebMock README](https://github.com/bblimke/webmock), [SimpleCov branch coverage configuration](https://github.com/simplecov-ruby/simplecov/blob/main/docs/Configuration.md), [PropCheck Ruby gem](https://github.com/Qqwy/ruby-prop_check), [PropCheck RubyGems package](https://rubygems.org/gems/prop_check), and [Appraisal README](https://github.com/thoughtbot/appraisal).

## Process/filesystem/CLI examples

The process/filesystem/CLI lane contains fences **45, 148, and 150**.

| Fence | Correction / verification | Remaining host assumptions |
|---:|---|---|
| 45 | Added explicit `require "open3"` and `require "rbconfig"`. | Child process must load a test-owned installed gem artifact using an isolated `GEM_HOME`/`GEM_PATH`; `my_gem` must not resolve to an unrelated global install. |
| 148 | Retains the v2.66 `require "stringio"`; uses injected output/error streams and an exporter spy. | Consumer `ExportCommand` and `Exporter` contracts. |
| 150 | Added explicit `require "rake"`. A separate plain-Ruby probe using Rake 13.2.1 created an isolated `Rake::Application`, extended `Rake::DSL`, defined `reports:daily`, invoked it with `2026-12`, and observed the argument. | This confirms the Rake DSL/task-argument sequence only. The RSpec wrapper and real Rails `.rake` task loading still require the host app. |

Sources: [Rake::DSL API](https://ruby-doc.org/stdlib-trunk/libdoc/rake/rdoc/Rake/DSL.html), [Rake::Application API](https://ruby-doc.org/stdlib-trunk/libdoc/rake/rdoc/Rake/Application.html), and [Appraisal dependency-set semantics](https://rubydoc.info/gems/appraisal).

## Classifier correction

The browser matcher pattern previously matched the `within(` substring in `be_within(0.01)` and `a_value_within(0.01)`. This incorrectly moved two RSpec Core tolerance matcher examples into Browser/system. The regular expression now requires `within(` to be a standalone token using a negative lookbehind for identifier characters. Two regression cases are included; the classifier reports **11/11 self-tests passed** and the corrected counts above.

## Validation and runtime limits

| Check | Result |
|---|---:|
| RSpec Ruby fences parsed by Ruby 3.3.8 | 161/161 |
| Minitest Ruby fences parsed by Ruby 3.3.8 | 148/148 |
| Ruby syntax errors | 0 |
| Classifier routing | 161/161, one primary lane each |
| Classifier regression checks | 11/11 passed |
| Rake 13.2.1 plain-Ruby task API probe | Passed; task received `"2026-12"` |
| Current handbook RSpec examples run using RSpec | 0/161 |

The local environment does not have RSpec, Rails/RSpec Rails, Capybara, Selenium WebDriver, WebMock, SimpleCov, PropCheck, Appraisal, or GraphQL-Ruby installed. `require "rspec/core"` fails with `LoadError`; previous pinned installation attempts failed because DNS could not resolve `rubygems.org`. The Rake probe is not an RSpec execution, and all Rails/browser/third-party examples remain source-reviewed and syntax-checked only.

## Extracted reproducibility bundle

This audit package contains `fence-*.rb` snapshots for all 17 reviewed fences, a manifest with source line ranges and SHA-256 checksums, the v2.67 classifier and JSON output, the Rake API probe, and the complete source-audit report. The canonical handbooks remain the authoritative text.
