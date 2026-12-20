# Stack pack manifest (`pack.yml`)

**Status**: current. Replaces the provisional `stack-pack/manifest.yml` (`api_version: 1`, six-method SDK proposal), retired in Iteration 207. RFC 0001 remains the design history.

**Authority**: the kit's own loader, in `agentic-sdlc-kit`:

- schema: `packages/contracts/src/stack-pack/manifest.ts` (`StackPackManifestSchema`, strict: unknown keys are refused);
- admission and set rules: `packages/core/src/packs/admit.ts` and `load.ts`;
- decision record: ADR-0045 (first-party stack packs).

**Local mirror**: `scripts/kit_stack_pack_conformance.rb`, run by `bin/validate` and the `stack-pack-contract` CI job. It mirrors the strict shape so a drift fails here without a Node toolchain. It is not the authority.

**Final check**: the `kit-pack-conformance` CI job builds the kit at a pinned commit and runs `kit packs install stack-pack/agentic-rails-pack`. Admission is the kit's own acceptance test.

---

## 1. Location and identity

The pack lives at `stack-pack/agentic-rails-pack/pack.yml`.

The kit refuses a pack whose `id` differs from its directory name (`id-mismatch`). The directory is therefore named after the id, not after the repository. The id is `agentic-rails-pack`, the repository's name since Phase 5 of RFC 0001.

## 2. What the pack declares

| Field | Value | Why |
|---|---|---|
| `schemaVersion` | `1` | The kit's schema version. |
| `stacks` | `agentic-rails` | The stack this pack claims. |
| `detection` | `config/application.rb` and `Gemfile` | A Rails application. |
| `supersedes` | `ruby-rails` | When this pack's detection holds, the shipped `ruby-rails` claim is removed rather than run alongside it. |
| `tools` | `rspec` (`.rspec`), `rubocop` (`.rubocop.yml`) | Names that `commands` may test for. |
| `commands.test` | `bundle exec rspec` when `rspec` is present, otherwise `bin/rails test` | RSpec first. A pack that always ran `bin/rails test` would regress RSpec applications. |
| `commands.lint` | `bundle exec rubocop` when `rubocop` is present | |
| `codeIntelligence` | `rails-flow-explorer`, health `rfe_health` | Carried over from the shipped `ruby-rails` pack. Superseding it without this would drop the rails-flow-explorer integration. |

Fields the pack deliberately does not declare:

- **Scanner policy** (rubocop, brakeman, bundle-audit as required). The schema has no scanner field. Scanner defaults are kit data (`review-presets.json`), not pack data.
- **`skills`, `references`, `templates`, `ruleSets`.** The skills stay in this repository's `skill-manifest.yml` and are consumed through the Agent Skills surface, not through the kit's pack loader.

## 3. Rules the loader enforces

- Directory name equals `id`.
- Every `detection.stack` is listed in `stacks`.
- Every `commands.<step>[].when` names a declared tool.
- `supersedes` names a stack another loaded pack declares, and never one of this pack's own stacks.
- `argv` is a non-empty array of non-empty strings. A shell string is refused.
- Installation is refused if the candidate would knock out a pack that loads today. The candidate is judged against the shipped set.

## 4. Verification

```bash
ruby scripts/kit_stack_pack_conformance.rb                 # structural mirror; part of bin/validate
bundle exec rspec spec/kit_stack_pack_conformance_system_spec.rb # failure modes, including the retired-file refusal
```

With a built kit checkout (`pnpm run build` in `agentic-sdlc-kit`):

```bash
project="$(mktemp -d)" && cd "$project"
node <kit>/packages/cli/dist/index.js packs install <this-repo>/stack-pack/agentic-rails-pack
node <kit>/packages/cli/dist/index.js packs list
```

## 5. Not verified here

- The kit-side CI job has not run in CI; it was run locally against the kit at the same commit.
- Whether an installed copy of this pack, inside a consumer project, detects and runs its commands end to end against a real Rails app. That is the real-app evaluation lane, tracked as E-05 in the kit's `docs/roadmap/ECOSYSTEM-BACKLOG.md`.
