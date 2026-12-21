# JavaScript strategy for Rails applications

Reference for the `rails-hotwire` skill. Load it on demand when choosing or changing how JavaScript is delivered or how Hotwire interacts with the asset pipeline.

## Strategy choices

Rails supports several JavaScript delivery strategies. Choose deliberately and document the choice:

- import maps for browser-native ESM with no bundler;
- jsbundling-rails for esbuild, rollup, or webpack;
- Turbo for navigation, frames, and streams;
- Stimulus for behavior attached to server-rendered HTML;
- asset-build contracts for cache keys, fingerprints, and production parity.

Do not migrate tools without inspecting the lockfile, Rails version, deployment build path, and current asset pipeline.

## Decision rules

1. Prefer the simplest strategy that satisfies the application's interactivity needs.
2. Keep server-rendered HTML as the source of truth unless a client-side state requirement is explicit.
3. Use Turbo for navigation and partial updates before adding a client-side framework.
4. Use Stimulus for behavior attached to DOM elements, not for large client-side state.
5. Use a bundler only when import maps cannot satisfy dependency, build, or compatibility requirements.
6. Keep asset build commands reproducible in development and CI.
7. Test JavaScript behavior with deterministic browser/system tests where the protocol matters.
8. Do not claim production parity from a single local build.

## Verification

- [ ] JavaScript delivery strategy is documented.
- [ ] Build commands are reproducible in CI.
- [ ] Turbo/Stimulus behavior has focused tests.
- [ ] Asset output is verified in a clean production build.
- [ ] No unnecessary bundler or framework migration is introduced.