# CD-04 — skills alignment inventory (NEMESIS program)

Step 0 inventory before any CD-04 edits (PROGRAM §1.2). This records the
surface that restates pack-owned data (command lists, gate tables, policy
verdicts) so the alignment can replace restatements with references to
pack-owned data by name, never by copying. No code changes accompany it.

## Reference format (proposed)

Pack-owned data lives in `agentic-rails-pack` `stack-pack/…/profile.json`
(CT-05: impactRules, commands, significance, conventions). Skills reference
it by name:

    See the pack-owned command data: agentic-rails-pack#commands.test
    (resolved from stack-pack/agentic-rails-pack/profile.json).

A skill MUST NOT restate an argv list, a gate table, or a policy verdict the
pack owns (CD-04, ENF-10). Grep checks in workspace CI enforce it.

## Restated command lists found (grep: bundle exec rubocop|rspec|brakeman|
bundle-audit|bin/rails test|bin/rails db:) — 27 files

### skills/ (17)
- skills/acceptance-contracts/SKILL.md
- skills/agent-workflow/SKILL.md
- skills/agent-workflow/references/ruby-rails-mcp-tools.md
- skills/ai-code-review/scripts/run_focused_tests.sh
- skills/change-review/SKILL.md
- skills/cross-session-memory/SKILL.md
- skills/rails-agents-md/SKILL.md
- skills/rails-application-bootstrap/SKILL.md
- skills/rails-database-engineering/SKILL.md
- skills/rails-database-engineering/references/seed-data.md
- skills/rails-quality-gate/SKILL.md
- skills/rails-quality-gate/references/gate-script-template.md
- skills/rails-release-engineering/SKILL.md
- skills/rails-routing/SKILL.md
- skills/rails-security/SKILL.md
- skills/rails-test-engineering/references/parallelism-performance-ci.md
- skills/rubocop/SKILL.md
- skills/ruby-debugging/references/feedback-loops.md
- skills/ruby-gem-development/SKILL.md
- skills/ruby-runtime-compatibility/SKILL.md

### patterns/ (7)
- patterns/rails/deployment-gate.md
- patterns/rails/scaffold-lifecycle.md
- patterns/ruby/rubocop-review.md
- patterns/testing/asset-build-testing.md
- patterns/testing/flaky-test-diagnosis.md
- patterns/testing/rspec-betterspecs-audit.md
- patterns/testing/test-performance-budget.md

## Other skills repos (same grep, npm-flavoured commands)

- node-agent-skills: 7 files (node-skill-pack-installation,
  node-skill-packaging, node-ruby-integration,
  node-repository-forensics, node-testing,
  node-skill-pack-manifest-governance, node-build-engineering)
- react-agent-skills: 1 file (frontend-e2e)
- operator-persona-skills: 0 files

## Classification (why each restatement exists)

1. **Illustrative examples** (`skills/rubocop/SKILL.md` `bundle exec rubocop
   --show-cops`): a teaching example of the tool itself, not the pack's
   authoritative argv. Alignment: keep examples that teach the tool; mark
   them "example, not the pack command" and point to the pack data.
2. **Fallbacks when no repo command exists** (same file, "When no command
   exists, prefer `bundle exec rubocop`"): the pack already owns a
   first-applicable command list (`profile.json commands.test`), so the
   skill should say "use the pack-owned command list" instead.
3. **AGENTS.md templates** (`skills/rails-agents-md/SKILL.md`): the skill
   teaches how to WRITE an AGENTS.md for a repo, including its verification
   commands. This is generated-content guidance, not a restatement of the
   pack's own gates — the generated file should point at pack-owned data.
4. **Gate script templates** (`rails-quality-gate/references/…`): a script
   the skill generates for a repo. The argv it embeds is the template's
   product; the skill should note the pack owns the authoritative argv.
5. **Prose mentions** (`agent-workflow`, `change-review`, others): one-line
   prose restatements. Each becomes a reference by name.

## Proposed CD-04 pass (per file, one PR per repo)

- Replace restated argv with `agentic-rails-pack#commands.<step>` references.
- Keep tool-teaching examples, labelled as examples.
- Gate tables and policy verdicts: none found by grep (no restated risk
  tables in skills/patterns) — the pack's impactRules/significance own
  them, and nothing else currently restates them.
- Add the ENF-10 grep to workspace CI: fail on
  `bundle exec (rubocop|rspec|brakeman)|bundle-audit check` in skills/
  and patterns/ outside labelled example blocks and generated-template
  markers.

## Step-0 conclusion

The restatement surface is 27 files in ruby-agent-skills, 7 in
node-agent-skills, 1 in react-agent-skills, 0 in operator-persona-skills.
Most are prose mentions and fallback guidance; a few are generated-template
products. No gate tables or policy verdicts were found restated. The
alignment is mechanical once the reference format above is approved.
