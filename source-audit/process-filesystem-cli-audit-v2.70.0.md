# Process/filesystem/CLI fence audit — v2.70.0

## Scope

The v2.70 classifier routes four of the 161 Ruby fences to Process/filesystem/CLI. Each exact source fence was extracted and syntax-checked. Two plain-Ruby probes were run where the current environment provides the relevant standard library/runtime. Neither probe uses RSpec.

| Fence | Subject | Dependencies | Syntax |
|---:|---|---|---|
| 45 | ### 28.2 Verify entry-point and load-order behavior | open3, rbconfig, my_gem | passed |
| 148 | ### 61.2. Test OptionParser using fresh argument arrays | stringio | passed |
| 150 | ### 61.7. Exercise Rake task arguments, prerequisites, and namespacing | rake | passed |
| 154 | ### 63.4. Verify dependency resolution and loadability at the edges | bundler, open3, rbconfig, my_library | passed |

## Findings and checks

- Fence 45 uses `Open3` and `RbConfig` to check a public gem entry point in a fresh Ruby process. The actual installed gem artifact and child environment remain consumer-owned.
- Fence 148 explicitly loads `stringio` before using `StringIO` streams in the command spec.
- Fence 150 restores the prior `Rake.application` in `ensure`. The task argument/DSL body was probed with the installed Rake runtime; this is not an RSpec run.
- Fence 154 was moved from the RSpec Core lane because it invokes a child interpreter through `Open3` and Bundler. It now uses `Bundler.with_unbundled_env` plus `Open3.capture3` to start a fresh process with `CORE_ONLY_GEMFILE`; this prevents the parent application bundle from leaking into the alternate-bundle check. Replace `MyLibrary::OptionalAdapter` with the consumer's actual adapter constant.

## Verification

- Process/filesystem/CLI Ruby syntax: **4/4 passed**.
- Bundler 2.5.22 `with_unbundled_env` + Open3 environment-isolation probe: **passed**; no real child bundle was installed or executed.
- Rake task argument/lifecycle probe: **passed** with installed Rake 13.2.1; plain Ruby only.
- Current-handbook RSpec runtime for these fences: **0**. RSpec remains unavailable because RubyGems DNS resolution fails.
