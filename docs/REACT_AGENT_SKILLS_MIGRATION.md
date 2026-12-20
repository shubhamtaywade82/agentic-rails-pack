# React + TypeScript Frontend Skill Migration

The frontend engineering subsystem is being split into shubhamtaywade82/react-agent-skills.

## Deprecation boundary

The following Ruby-pack skills are deprecated for new standalone React/TypeScript work:

| Ruby pack skill | Replacement |
| --- | --- |
| typescript-core-engineering | react-agent-skills / typescript-core-engineering |
| typescript-type-design | react-agent-skills / typescript-type-design |
| typescript-runtime-contracts | react-agent-skills / typescript-runtime-contracts |
| react-component-engineering | react-agent-skills / react-component-engineering |
| react-state-effects | react-agent-skills / react-hooks-effects + react-state-management |
| react-data-fetching | react-agent-skills / react-data-fetching |
| react-testing-engineering | react-agent-skills / react-testing-engineering + frontend-e2e |
| react-accessibility-performance | react-agent-skills / react-accessibility + react-performance |
| react-architecture | react-agent-skills / react-architecture |

## Relocation policy

All nine standalone frontend skill directories, `patterns/react-typescript/`, and `evals/react-typescript/` have been relocated out of `agentic-rails-pack` and recorded under `relocated_skills:` in `skill-manifest.yml`. Upgrading via `bin/install` removes legacy relocated directories and prints their `react-agent-skills` destinations.

New frontend implementations should load the dedicated React pack. Rails, Ruby, PostgreSQL, security, API, and cross-boundary backend concerns remain owned by this repository.

rails-react-integration is retained as a cross-boundary integration skill. It is not removed by this migration because it covers the Rails + React integration surface rather than replacing either pack's standalone frontend/backend ownership. It belongs to the `rails` family. Its patterns live in `patterns/rails/`, its evaluation in `evals/rails-react-integration/`, and its "Composing with react-agent-skills" section assigns each side of a full-stack change. No retained skill, pattern, evaluation, or routing case depends on a relocated skill; `spec/react_agent_skills_deprecation_spec.rb` enforces this.

## Gate status (all satisfied)

| Gate | Status | Evidence |
| --- | --- | --- |
| 1. React pack merged and CI-verified | Done | `react-agent-skills` ships every replacement skill with passing `validate.yml` workflow |
| 2. Pattern/evaluation inventory verified | Done | Verified all 24 `patterns/react-typescript/*` files and 9 evaluation families exist in `react-agent-skills` |
| 3. Full-stack composition guidance | Done | `skills/rails-react-integration/SKILL.md` "Composing with react-agent-skills"; `router/ROUTING.md` cross-stack table |
| 4. Release note with replacement paths | Done for v1.2.0 | `docs/releases/v1.2.0.md`, included in the generated GitHub release notes and checked by `spec/release_archive_system_spec.rb` |
| 5. Downstream installation impact | Done | `relocated_skills` populated in `skill-manifest.yml`; `bin/install` removes relocated skills from existing installations and prints the destination (`spec/skill_pack_installer_system_spec.rb`) |
