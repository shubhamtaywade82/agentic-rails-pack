# XT-R1 Step 0 — agentic-rails-pack inventory (NEMESIS program)

Recorded before any NEMESIS change (PROGRAM §6.7 step 0). The kit consumes
this repo as a Ruby domain pack through its `ProfilePack` contract and the
RFE adapter (PROGRAM §5.2); this inventory is the evidence base for that
integration. No code changes accompany it.

## Repository shape

- Language: Ruby. Stack-pack directory: `stack-pack/agentic-rails-pack/pack.yml`
  (id `agentic-rails-pack`, stack `agentic-rails`, supersedes `ruby-rails`,
  kitCompatibility `>=1.32.1`). Schema: `agentic-sdlc-kit` stack-pack manifest
  (`packages/contracts/src/stack-pack/manifest.ts`).
- Skill library: `skills/` (107 agent-executable skills), `patterns/` (454),
  `evals/` (642 staged evaluation cases), system tests (127).
- Routing: `skill-manifest.yml` + `router/ROUTING.md` + `router/ROUTING_CASES.yml`.
- RFE integration: `rails_flow_explorer_rfe_mcp_system_test.rb` exists;
  `docs/CLAUDE_CODE_INTEGRATION.md` documents the MCP topology. RFE is
  consumed via MCP stdio (primary) / loopback HTTP fallback (PROGRAM §5.2).
- Commands/gates: `bin/verify-change` runs project gates and emits an
  evidence report (`docs/VERIFY_CHANGE.md`); RuboCop, rspec, brakeman,
  bundle-audit are the scanners.
- Adapters: `adapters/command_agent.rb`, `adapters/recorded_agent.rb`.
- MCP server: `lib/ruby_agent_skills/mcp_server/` (protocol, server, tools,
  cross-pack routing).
- Published surface: gem (Gemfile/Gemfile.lock), `lib/ruby_agent_skills/*`.

## Existing NEMESIS touchpoints

- `.nemesis/ci-agent.yml` (CI manifest, not product code).
- `kit_stack_pack_conformance_system_test.rb` validates the stack-pack
  against the kit's loader.
- `kitCompatibility: '>=1.32.1'` in `pack.yml` pins the kit floor.

## What the kit currently owns vs. what this repo owns (PROGRAM §1.2)

| Concept | Owner | Here |
| --- | --- | --- |
| RP-15 Rails impact rules, commands, conventions, RFE adapter | agentic-rails-pack | owned here (to be exposed as `ProfilePack`) |
| RP-16 FeatureGraph, rfe_* tools, loopback API | rails-flow-explorer | consumed via protocol only (no import) |
| RP-05 Verification planning | agentic-sdlc-kit | must NOT be re-implemented here |
| RP-03 Policy/risk | agentic-sdlc-kit | must NOT be re-implemented here |

## Gaps against PROGRAM §6.7 / §5.2

- No `ProfilePack` (TS interface, contracts CT-05) implementation is exposed
  yet: the kit needs `id`, `stack`, `impactRules`, `commands`,
  `significance`, `conventions`. These must be serialized from this repo's
  data (skills/patterns), not restated in the kit or in skills (CD-04).
- No RFE adapter (FeatureGraph → `TaskImpactReport`) in this repo.
- `kitCompatibility` floor must be raised to the published 2.0.0 once the
  kit release lands.
- Ruby/Rails skills must reference pack-owned command/gate data by name
  (CD-04); no command lists or gate tables may be restated in the skills
  repo.

## Step-0 conclusion

The pack already ships a stack-pack manifest the kit loads and a large skill
corpus. The W2 work is additive: expose the data the kit already consumes
through the `ProfilePack` contract and add the RFE adapter, without
duplicating any kit authority. No code changes accompany this inventory.
