# RFC 0001: Evolve `ruby-agent-skills` into `agentic-rails-pack`

**Status**: Draft — Phase 0 deliverable (read-only investigation + this document)
**Date**: 2026-12-11
**Owner**: @shubhamtaywade82
**Discussion**: this pull request
**Impact**: repository identity, consumption surfaces, evaluation system
**Supersedes**: none
**Relationship to PR #131**: orthogonal; this RFC neither depends on nor conflicts with it

---

## 0. What this RFC is — and what it deliberately does not do

This document is the Phase-0 deliverable of the evolution effort. It adds exactly one file
(`docs/rfc/0001-agentic-rails-pack.md`) and changes nothing else.

Phase-0 constraints honored (binding for this PR):

- no file renames, no deletions, no directory restructuring
- no publish-URL or release-identity changes
- no code, test, manifest, router, or CI changes
- the repository's current name, release tags, and archives remain untouched

Everything after this section is a **plan awaiting approval**. Execution happens only in
later, separate, individually reviewed pull requests — one phase per PR, never the whole
migration in one commit.

## 1. Summary

`ruby-agent-skills` will evolve, in place, into **`agentic-rails-pack`** — the canonical
Rails technology pack for the agentic ecosystem being assembled around it:

- **Same repository, same git history.** No new repo, no history rewrite. The rename is
  the last, gated step, not the first.
- **Two consumption surfaces from one corpus.**
  - **Surface A (existing, unchanged)**: an Agent Skills pack per the
    [Agent Skills specification](https://agentskills.io/specification) — installed via
    `bin/install` / `npx skills`, routed via the v3 MCP server.
  - **Surface B (new)**: an SDLC **Stack Pack** consumed by `agentic-sdlc-kit`
    through its proposed Stack Pack SDK — a declarative manifest interpreted by a
    trusted, versioned adapter on the kit side; zero executable code ships from this
    repo into the kit.
- **Rails AI alignment.** The pack adopts the operating disciplines the Rails AI
  initiatives converge on ([rubyonrails.org/ai](https://rubyonrails.org/ai)): project-level
  `AGENTS.md` as the normative entry, immutable acceptance contracts, independent
  verification with evidence reports, cross-session memory, and LeMans-style staged
  evaluation (atomic / feature / multi-step, fresh session per ticket).
- **Ecosystem positioning.** Five layers — generic SDLC core (the kit), technology packs
  (this), cross-cutting packs, repository intelligence (rails-flow-explorer), AI
  assistants. Three pack types — technology pack, Agent Skills pack, integration
  provider. This pack becomes the first occupying two of the three types at once.

## 2. Motivation

### 2.1 The pack already is more than a skill dump

The Phase-0 investigation (Section 3) confirms the repository is already a complete
agent-executable engineering system for Ruby/Rails: 104 skills, 454 patterns, 624
evaluation cases, 124 dedicated system/contract tests, a v3 cross-pack routing layer
with two companion packs, an MCP server, an MCP preflight policy, a provider-neutral
change verifier, an eval/benchmark harness with recorded-agent replay, a checksummed
offline release pipeline, and 202 recorded iterations of governance. The evolution is
not a rewrite; it is the last increment that makes the corpus addressable by the SDLC
kit as a first-class technology pack.

### 2.2 The ecosystem is forming around it

The target architecture (per the ecosystem design consultation):

1. **Generic SDLC core** — `agentic-sdlc-kit` stays technology-neutral: requirements,
   design, build, verify, ship, traceability. Stack-specific behavior moves out of the
   core into loadable packs. A parallel kit-side track externalizes the remaining
   stack hard-couplings in its core (scope: the kit's own RFC; this pack does not do
   that work).
2. **Technology packs** — loaded via the proposed Stack Pack SDK interface:
   `detect / contributeProfile / resolveCommands / getRules / getSkills /
   getVerificationChecks`, backed by a declarative manifest and a trusted, versioned
   adapter bundled with the kit. The kit never executes arbitrary downloaded code.
3. **Cross-cutting packs** — security, review, planning disciplines that apply to any
   stack.
4. **Repository intelligence** — `rails-flow-explorer` (RFE), already integrated: all
   twelve `rfe_*` tools are classified in `mcp/permissions.yml`, with a fail-closed
   preflight policy and a dedicated system test.
5. **AI assistants** — Claude Code first; also Cursor, Codex, Continue, Copilot,
   Aider. They read `AGENTS.md`, load skills, call MCP tools.

Rails sits in a strong position for this ecosystem — convention over configuration
(less prose to state), token efficiency (conventions compress context), and deep
training-data coverage. A Rails technology pack that encodes those conventions is
leveraged, not just additive.

### 2.3 The Rails AI initiatives set the operating bar

From [rubyonrails.org/ai](https://rubyonrails.org/ai) and the initiative briefings:

- **LeMans-style evaluation** — staged harness: atomic single-contract tasks, feature
  tickets, and multi-step work, scored by hidden tests; accuracy averaged across runs.
- **Stage-3 failure modes observed (2026-10-13 briefing)**: (a) breaking existing
  acceptance contracts, (b) missing production-readiness, (c) forgetting architecture
  decisions across sessions. These three become first-class eval assertions here.
- **AGENTS.md as the normative entry** — one canonical project-level contract;
  per-tool files (`CLAUDE.md`, etc.) reference it rather than fork it.
- **Independent verification** — never claim an unrun check passed; report evidence.
- **Cross-session memory** — bounded, secret-free state carried across sessions.

This pack already models several of these internally (`AGENTS.md` canonical +
`CLAUDE.md` pointer; `bin/verify-change` evidence discipline; anti-weakening guards).
The evolution turns them from internal practice into teachable, evaluable skills and
into surfaces the kit can consume.

### 2.4 Why in-place evolution, not a new repository

- Git history and the 202-iteration audit trail stay attached to the same commits.
- Installed consumers, pinned refs, `v1.6.0` archives, and `SHA256SUMS` keep resolving.
- The companion packs' cross-pack snapshots (`data/cross-pack/*.snapshot.yml`) stay
  valid until a coordinated re-pin at the final phase.
- The rename becomes a coordinated, reversible final step (GitHub redirects old URLs),
  instead of a day-one break for every existing consumer.

## 3. Current state — Phase-0 investigation findings (verified 2026-12-11)

All facts below were read from `main` @ `8db838a4` and open PR #131 on 2026-12-11.

### 3.1 Verified inventory

| Capability | Count / state | Enforced by |
|---|---|---|
| Skills (`skills/*/SKILL.md`) | **104** | `bin/validate`; `scripts/audit_repository_completeness.rb` |
| Implementation patterns | **454** | same |
| Evaluation cases | **624** across 30 families under `evals/` | same |
| Dedicated system/contract tests | **124** files in `test/` | `bin/validate` executes all |
| Manifest | `schema_version: 3` (legacy v2 fields intact) | `bin/cross-pack-verify`; `test/cross_pack_v3_contract_system_test.rb` |
| Latest release | `v1.6.0` archive + `SHA256SUMS` | `release.yml` (tag-triggered) |
| Iterations recorded | **202** (PR #131 bookkeeping) | `CHANGELOG.md`, `docs/ITERATIONS.md` |

PR #131 ("End-to-end pack review: 65 findings and fixes") is open: 26 commits, 66
files, `mergeable_state: clean`, validate green on Ruby 3.2/3.3/3.4.

### 3.2 Existing seams the evolution builds on (no rework needed)

1. **Cross-pack v3.1 is implemented** (`docs/CROSS_PACK_SCHEMA.md`): companions
   (`react-agent-skills`, `node-agent-skills`), seam contracts
   (`rails-react-integration`, `rails-node-integration`), name-collision registry,
   snapshots, language-aware routing, mirrored MCP tools on both sides. This is prior
   art proving that a declarative, machine-checkable inter-pack contract already
   works for this repository — the stack-pack manifest follows the same philosophy.
2. **RFE integration**: all twelve `rfe_*` tools classified in `mcp/permissions.yml`;
   fail-closed preflight with `capability_aliases` resolved read-side by `Policy`;
   `test/rails_flow_explorer_rfe_mcp_system_test.rb`.
3. **`bin/verify-change` already is independent verification**: provider-neutral,
   stdlib-only, `pass`/`fail`/`incomplete` (never an unrun check reported as passed),
   `--strict` for CI, git provenance, owning-skills routing hints.
4. **`bin/runtime-profile` is a `detect()` primitive**: resolves actual
   Ruby/Rails/Bundler/CI versions from repository evidence, distinguishing resolved
   versions from declared constraints.
5. **Eval/benchmark harness**: `bin/eval` (list/show/packet/run), `bin/benchmark
   campaign`, `adapters/command_agent.rb` + `recorded_agent.rb`, 624 deterministic
   cases, campaign/evidence schemas under `docs/`. This is the substrate for staged
   evaluation.
6. **`AGENTS.md` is already canonical and `CLAUDE.md` is already a pointer file** —
   the normative-entry/reference pattern this evolution will teach to consuming repos.
7. **Anti-weakening guards exist**: `test/validation_gate_integrity_system_test.rb`
   and `test/fixture_verifier_weakening_test.rb` machine-check "never weaken a
   validator/fixture" — the exact rule the migration itself must obey.

### 3.3 Gap analysis vs the target

| # | Target capability | Current state | Gap |
|---|---|---|---|
| 1 | Agent Skills consumption surface | Complete: spec, installer, verifier, doctor, MCP | **None** — preserved as Surface A |
| 2 | Cross-pack routing with companions | v3.1 implemented both sides | None — informs stack-pack design |
| 3 | RFE (repository intelligence) integration | Tools classified, preflight, tests | None — becomes pack input to kit's RFE layer |
| 4 | SDLC Stack Pack surface for `agentic-sdlc-kit` | **Absent** | NEW: `stack-pack/manifest.yml` + SDK conformance |
| 5 | Project-level `AGENTS.md` discipline for consuming repos | Pack models it internally | NEW skill (Phase 3) |
| 6 | Immutable acceptance contracts | Evals + `verify-change` evidence exist as primitives | NEW named discipline (Phase 3) |
| 7 | Independent verification | `bin/verify-change` | Present; expose via `getVerificationChecks` (Phases 1–2) |
| 8 | Cross-session memory | Absent | NEW convention (Phase 3) |
| 9 | LeMans-style staged evaluation (fresh session per ticket) | Single-task eval contracts + campaign harness | NEW staged protocol + Stage-3 failure-mode assertions (Phase 4) |
| 10 | Identity `agentic-rails-pack` | `ruby-agent-skills` | Rename, gated, last (Phase 5) |

## 4. Goals and non-goals

**Goals**

- **G1** One corpus, two consumption surfaces; zero content duplication between them.
- **G2** A declarative stack-pack manifest the kit can consume without executing any
  code from this repository.
- **G3** SDK conformance testable on this side (all six methods resolvable from real
  data) even before the kit-side adapter ships.
- **G4** Rails AI operating disciplines as skills + evals, not prose only.
- **G5** Reversible, phased migration; existing tests never weakened.
- **G6** The rename happens last, behind an explicit approval gate.

**Non-goals**

- **N1** No new repository, no history rewrite.
- **N2** Not a centralized skill registry — cross-pack relationships stay per-pack
  (unchanged v3 scope).
- **N3** Not a general SDLC framework — the kit owns process; this pack owns Rails
  substance.
- **N4** No executable plugins into the kit; no auto-discovery of packs; no
  cross-pack eval unification.
- **N5** No weakening, deletion, or consolidation of the existing 124-test suite,
  validators, or fixtures to make the migration easier.

## 5. Target architecture

### 5.1 Two consumption surfaces, one corpus

**Surface A — Agent Skills pack (unchanged).** `skills/<name>/SKILL.md` per the Agent
Skills specification; `bin/install` (claude/codex/copilot/agents layouts; user/project
scope; `--ref` pinning); `npx skills add` per-skill installs; MCP server with five
tools; `bin/skill-pack-verify` / `bin/skill-pack-doctor` / `bin/cross-pack-verify`.
Any change in any phase that breaks Surface A is a bug and blocks the phase.

**Surface B — SDLC Stack Pack (new).** One declarative `stack-pack/manifest.yml`,
interpreted by a trusted, versioned adapter that ships with `agentic-sdlc-kit`. The
pack publishes data; the kit owns execution. The two surfaces meet in exactly one
place: the manifest's `skills:` pointer names `skill-manifest.yml`, so skills are
never duplicated between surfaces.

### 5.2 Stack Pack manifest — draft v1

```yaml
# stack-pack/manifest.yml — DECLARATIVE DATA ONLY (Phase 1 deliverable)
api_version: 1                      # stack-pack manifest schema version
kind: technology-pack
id: agentic-rails-pack              # stable identifier, decoupled from repo name
display: Agentic Rails Pack
language: ruby
runtimes:                            # VersionConstraint-consumable ranges
  ruby: ">= 3.2"
  rails: ">= 7.0"
detection:                          # input to the kit's detect()
  markers:
    - path: Gemfile
      contains: rails
    - path: config/application.rb
      contains: "class Application < Rails::Application"
    - path: bin/rails
profile:                            # input to contributeProfile()
  conventions:
    - AGENTS.md is the normative agent entry; per-tool files reference it
    - test-first at agreed seams; evidence over assumptions
    - repository conventions over invented conventions
  defaults:
    test_command: bin/rails test
    system_test_command: bin/rails test:system
commands:                           # input to resolveCommands()
  - id: verify-change
    exec: bin/verify-change
    purpose: change verification with evidence report (pass/fail/incomplete)
    runs_in: consumer-project
  - id: runtime-profile
    exec: bin/runtime-profile
    purpose: resolve Ruby/Rails/Bundler versions from repo evidence
    runs_in: consumer-project
rules:                              # input to getRules()
  - AGENTS.md                      # canonical engineering contract
  - router/ROUTING.md               # cross-skill composition rules
skills:                             # input to getSkills()
  manifest: skill-manifest.yml      # v3; single source of truth, never copied
  mcp:
    server: bin/mcp-server
    tools: [list_skills, get_skill, route_prompt, list_companions, route_cross_pack]
verification:                       # input to getVerificationChecks()
  - id: verify-change
    exec: bin/verify-change
    strict: true
  - id: skill-pack-verify
    exec: bin/skill-pack-verify
    purpose: installed-pack integrity
  - system_tests: test/             # 124 dedicated system/contract tests
  - evaluation_cases: evals/       # 624 deterministic cases
compatibility:
  sdk: agentic-sdlc-kit/stack-pack-sdk ">= 1.0"   # adapter negotiated by the kit
distribution:
  git: https://github.com/shubhamtaywade82/ruby-agent-skills   # unchanged (RFC phase)
  releases: vX.Y.Z tags + SHA256SUMS archives                    # unchanged (RFC phase)
```

Field set is deliberately minimal and mirrors the SDK proposal; exact key names are
pinned when the kit-side RFC freezes its contract (Open question Q1).

### 5.3 SDK interface mapping — what the kit can resolve from this pack today

| SDK method (proposal) | Resolves to (existing asset) | Phase added |
|---|---|---|
| `detect()` | `detection.markers` + `bin/runtime-profile` evidence | 1 |
| `contributeProfile()` | `profile` fragment: language, runtimes, conventions, defaults | 1 |
| `resolveCommands()` | `commands` registry (exec, purpose, runs-in, safety class) | 1 |
| `getRules()` | `AGENTS.md` + `router/ROUTING.md`; per-skill `## <Domain> changes` contracts reached via `skills.manifest` | 1 |
| `getSkills()` | `skill-manifest.yml` (v3) via manifest read or MCP `list_skills`/`route_prompt` | 1 |
| `getVerificationChecks()` | `bin/verify-change`, `bin/skill-pack-verify`, system tests, eval cases | 1–2 |

### 5.4 Trust and security model

1. **The manifest is data.** Schema-validated; unknown keys are rejected, not ignored;
   no `eval`, no script URLs, no code fields.
2. **The kit executes only its own adapter.** Adapters ship with the kit, are versioned
   by `api_version`, and are reviewed there. Nothing downloaded from this pack is
   executed by the kit.
3. **Pack commands run in the consumer's project, at the user's direction** — same
   fail-closed classification discipline as `mcp/permissions.yml` preflight
   (`capability_profiles`, no silent allow-listing).
4. **Integrity**: `vX.Y.Z` tags + checksummed archives (existing pipeline); the kit's
   `packs.lock` pins tag + SHA (kit-owned artifact).
5. **Priority model** (binding for all surfaces): pack recommendations rank **4** —
   below mandatory safety constraints (**1**), developer decisions (**2**), and
   verified repo conventions (**3**) — and above bare agent suggestions (**5**). A
   pack never overrides a repo's own verified convention.

### 5.5 `.ai-kit/` artifacts (kit-owned, pack-fed)

When installed as a stack pack, the kit writes `.ai-kit/` (`project.yml`,
`packs.lock`, `skills-manifest.json`, `state/`, `reports/`). This pack never writes
into `.ai-kit/`; it only supplies the declarative inputs the kit renders there.
`state/` is also where cross-session memory and acceptance-contract indexes live in
kit-driven projects (Phase 3 supplies the conventions; Section 5.6).

### 5.6 Rails AI alignment layer (new skills, Phases 3–4)

1. **Project `AGENTS.md` discipline** (working name `rails-agents-md`): establish and
   maintain the consuming repo's `AGENTS.md` as the single normative agent entry —
   conventions with evidence, verification commands, architecture-decision index —
   while per-tool files (`CLAUDE.md`, `.cursorrules`, …) reference it, never fork it.
   The pack's own `AGENTS.md` remains this repository's internal engineering contract;
   the two are distinct and the skill says so explicitly.
2. **Immutable acceptance contracts** (working name `acceptance-contracts`): per
   feature, an explicit acceptance list created test-first (extends the existing
   `planning-spec` seams). Once a criterion is green it may change only via an
   explicit contract-change entry, never silently weaken. Machine-check mirror of the
   pack's own `fixture_verifier_weakening_test.rb` discipline.
3. **Independent verification**: `bin/verify-change` semantics (evidence, not
   conclusions; `incomplete` ≠ `pass`; `--strict` for CI) exposed to the kit via
   `getVerificationChecks` and taught by the workflow skills.
4. **Cross-session memory** (working name `cross-session-memory`): bounded, secret-free
   state carried across sessions — architecture decisions (index to ADRs), acceptance
   contract index, open questions, verification commands. No chat-log carryover; no
   credentials; git-hostile content never stored.
5. **LeMans-style staged evaluation** (Phase 4): new `evals/staged/` family +
   harness protocol on the existing `bin/eval` / `bin/benchmark` / `adapters/`
   substrate.
   - Stage 1 **Atomic** — single-contract tasks (the existing 624 cases already
     largely have this shape).
   - Stage 2 **Feature** — a vertical feature on a fixture Rails app touching
     multiple contracts.
   - Stage 3 **Multi-step** — a multi-ticket effort, **fresh session per ticket**,
     agent keeps only code + notes (no conversation carryover).
   - Stage-3 scoring asserts the three observed failure modes: existing acceptance
     contracts still green; production-readiness gates (migration safety, rollback,
     observability) satisfied; architecture decisions respected across sessions.

### 5.7 What the evolution does NOT change about Rails substance

Skills, patterns, evals, router, and validators keep their current families, names,
and contracts. The stack-pack manifest references them; it does not restack them. If a
future skill split is ever warranted, it goes through the existing
`docs/SKILL_CONTRACT.md` discipline on its own merits, not as part of this migration.

## 6. Migration plan — six phases, one PR each

Summary table:

| Phase | Deliverable | Touches existing files? | Gate |
|---|---|---|---|
| 0 (this PR) | This RFC | adds one doc only | RFC approved in review |
| 1 | `stack-pack/manifest.yml` + schema audit + contract test | additive; `bin/validate` wiring | maintainer approve |
| 2 | SDK conformance self-check (`bin/stack-pack-verify`) + CI job | additive | maintain CI green |
| 3 | Rails AI skills: `rails-agents-md`, `acceptance-contracts`, `cross-session-memory` (+ evals, patterns) | manifest/router registration (standard new-skill path) | maintain approve |
| 4 | `evals/staged/` staged harness + fresh-session protocol + Stage-3 assertions | additive + harness | maintain approve |
| 5 | Identity switch: rename repo, publish URLs, companion re-pin coordination | broad but mechanical | **explicit separate approval** |

**Rules binding on every phase**

- **TDD**: the phase's failing test(s) land first, in the same PR, before the
  implementation commit; red → green → refactor (per this repo's AGENTS.md
  test-first-at-agreed-seams rule).
- **Never weaken an existing test, validator, or fixture.** If a test must change, it
  must become strictly stronger, in its own commit, with stated rationale. The
  existing `validation_gate_integrity` and `fixture_verifier_weakening` guards apply
  to this migration's own commits.
- One phase = one PR; bisectable, one-logical-change commits; no `Co-Authored-By`
  trailers (repo convention).
- `bin/validate` + CI (Ruby 3.2/3.3/3.4 matrix) green before merge; every phase
  records its iteration in `CHANGELOG.md` + `docs/ITERATIONS.md`.
- No phase mixes content changes with the rename; the rename is Phase 5 alone.
- Each phase is revertible by reverting its PR; no phase deletes consumer-facing
  surface before Phase 5.

**Phase detail**

- **Phase 1 — stack-pack manifest (additive).** Commits: (a) failing
  `test/stack_pack_manifest_system_test.rb` (asserts manifest exists, parses,
  schema-valid, markers resolve, commands/rules/skills/verification paths exist);
  (b) `stack-pack/manifest.yml` + `scripts/audit_stack_pack_manifest.rb` wired into
  `bin/validate`; (c) `docs/STACK_PACK_SCHEMA.md`. Exit: validate green; Surface A
  untouched.
- **Phase 2 — SDK conformance.** Commits: (a) failing
  `test/stack_pack_sdk_conformance_system_test.rb` — for each of the six SDK methods,
  resolve real data through the manifest and assert completeness (e.g.
  `getSkills()` count == 104 == manifest entries == on-disk SKILL.md count);
  (b) `bin/stack-pack-verify` CLI wrapper; (c) CI job `stack-pack-contract` in
  `validate.yml`. Exit: conformance green in CI.
- **Phase 3 — Rails AI skills.** One skill per PR-sized commit set, each following the
  repo's new-skill checklist (SKILL.md, manifest entry, router row, eval file, system
  test where integration exists). Exit: three skills registered, validated, and
  cross-referenced from the planning layer (`planning-spec` ↔ acceptance contracts).
- **Phase 4 — staged evaluation.** (a) `evals/staged/` schema + fixtures; (b)
  fresh-session harness protocol on `adapters/recorded_agent.rb` (per-ticket session
  boundary; keep code + notes only); (c) Stage-3 failure-mode assertions; (d) campaign
  manifest + docs. Exit: a smoke campaign runs end-to-end; smoke ≠ capability
  evidence (existing rule) is kept in reporting.
- **Phase 5 — identity switch (gated).** Rename repository to `agentic-rails-pack`
  (GitHub redirects `ruby-agent-skills` URLs); update README/publish/archive naming;
  coordinate companion packs (`react-agent-skills`, `node-agent-skills`) re-pinning
  `cross_pack.companions[].repo` + snapshot refresh; verify redirects + archive
  resolution + `SHA256SUMS`. Requires its own approved change record; not scheduled
  until Phases 1–4 are merged and stable.

## 7. Testing strategy

- **Baseline**: the existing 124 system/contract tests run unchanged in every phase;
  any red is a stop-the-line defect of that phase.
- **New tests per phase**: Phase 1 — manifest schema (valid + invalid fixtures);
  Phase 2 — SDK conformance (six methods, data parity), manifest-injection
  adversarial cases (unknown keys, `exec` in unexpected sections rejected);
  Phase 3 — per-skill evals + registration system tests; Phase 4 — staged harness
  integrity tests (fresh-session boundary enforced, Stage-3 assertions fire).
- **Kit-side (out of scope here, referenced for coordination)**: adapter conformance
  in the kit's own repo, priority-model precedence test (pack recommendation must not
  override a repo's verified convention).
- **Existing anti-weakening guards** apply to this migration's own test additions.

## 8. Compatibility, coordination, rollback

- **Surface A consumers** (`bin/install`, `npx skills`, MCP): byte-compatible through
  Phase 4 — no existing file they read changes semantics.
- **Companion packs**: cross-pack v3 sections untouched through Phase 4; Phase 5
  coordinates re-pins; `data/cross-pack/*.snapshot.yml` staleness window governs.
- **RFE**: `mcp/permissions.yml` unchanged; it becomes an input to the kit's
  repository-intelligence layer.
- **PR #131**: independent; merge order does not matter (no overlapping paths).
- **Rollback**: each phase reverts cleanly (additive files + wiring); Phase 5 is
  coordinated with companions and verified before archives switch naming.
- **Docs-validator caveat**: if `bin/validate`'s documentation-consistency audit flags
  the new `docs/rfc/` path, registration is added as a follow-up commit on this same
  branch — still additive.

## 9. Risks and mitigations

| Risk | Mitigation |
|---|---|
| Kit-side SDK field set not frozen yet | `api_version` on the manifest; field set pinned to the kit RFC (Q1); schema audit rejects unknown keys so drift is loud, not silent |
| Duplicate guidance channels (pack AGENTS.md vs project AGENTS.md vs kit core) | One rule, restated everywhere: repo's verified conventions outrank pack recommendations; pack's own AGENTS.md governs only this repository |
| Staged-eval harness complexity / determinism | Reuse recorded-agent replay; fresh-session boundary is a harness property, not agent goodwill; keep smoke ≠ capability rule in all reporting |
| Rename breaking mid-window consumers | Phase 5 only: GitHub redirects, pinned tags keep resolving, checksums published, companions re-pinned, redirect verification step |
| Migration ballooning into one mega-commit | One phase = one PR, enforced by this RFC's per-phase gates; AGENTS.md commit discipline unchanged |
| Kit drift making manifest stale | `cross-pack-snapshot-check`-style staleness window + `bin/stack-pack-verify` in CI |

## 10. Open questions for the maintainer

1. **Q1 — SDK contract freeze**: pin the kit-side Stack Pack SDK field set
   (`packages/contracts/src/stack-pack/manifest.ts` per the kit consultation) —
   which repo/PR owns the freeze, and when? Until then, manifest `api_version: 1`
   is provisional.
2. **Q2 — stable pack id now vs later**: adopt `id: agentic-rails-pack` in Phase 1 so
   the Phase 5 rename touches display name and publish URLs only (recommended), or
   keep `id: ruby-agent-skills` until the rename?
3. **Q3 — staged-eval fixture app**: generate the Stage-2/3 fixture Rails app on demand
   (reproducible, no maintenance) vs maintain it checked in (auditable, heavier)?
   Recommendation: generate on demand from an eval-packet template.
4. **Q4 — acceptance-contract storage in consuming repos**: `docs/acceptance/`
   (human-first) vs `.ai-kit/state/` (kit-first)? Recommendation: `docs/acceptance/`
   with a machine index, so it works with or without the kit.
5. **Q5 — Phase 5 timing and companion coordination window**: after Phases 1–4 plus a
   soak period? Which companion re-pins first?
6. **Q6 — skill names**: keep working names `rails-agents-md`,
   `acceptance-contracts`, `cross-session-memory`, or rename before registration
   (registration is cheap now, expensive after Phase 3).

## 11. References

- Rails AI hub (LeMans, Rails AI evaluation suite): https://rubyonrails.org/ai
- Agent Skills specification: https://agentskills.io/specification
- agentic-sdlc-kit: https://github.com/zeeshanhanif/agentic-sdlc-kit
  — kit-side Stack Pack SDK proposal (six-method interface, declarative manifest,
  trusted versioned adapter, ADR-0006 independently installable plugins,
  ADR-ECO-006 project kind vs stack, `docs/skills/SKILL_PACKS.md`), per the
  architecture consultation; concrete kit-side paths to be pinned by the kit's own
  RFC (Q1).
- rails-flow-explorer: https://github.com/shubhamtaywade82/rails-flow-explorer
- This repository: `AGENTS.md` (canonical contract), `CLAUDE.md` (pointer file),
  `docs/CROSS_PACK_SCHEMA.md` (v3), `docs/ITERATIONS.md`, `docs/STACK_MINIMALITY.md`,
  PR #131 (65-finding review).

---

**Approval**: merge of this PR records Phase-0 completion and acceptance of the
phased plan above (Phases 1–5 each open their own PR with their own gate). Comment
inline on any section; Phase-0 constraints keep this PR doc-only regardless of
review outcome.
