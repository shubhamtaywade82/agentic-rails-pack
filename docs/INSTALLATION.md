# Installation and Verification

The repository ships a provider-neutral installer for the agent-facing skill pack.

## Install

From a cloned checkout:

    bash bin/install --agent agents

Supported layouts are:

- `agents` / `codex`
- `claude`
- `copilot`

User scope installs into the corresponding user skill directory. Project scope installs into the selected project's agent skill directory.

Example:

    bash bin/install \
      --scope project \
      --agent claude \
      --project /path/to/your/rails-app

A release can be pinned by branch, tag, or commit:

    bash bin/install --ref v1.6.0 --agent claude

For local testing, the source repository can be overridden with `RUBY_AGENT_SKILLS_REPO`.

## Offline install from a release archive

A GitHub Release archive can be installed without git or network access. Extract the archive and run the installer from inside it (the installer detects the pack directory it lives in and uses it as the source):

    tar xzf agentic-rails-pack-vX.Y.Z.tar.gz
    cd agentic-rails-pack-vX.Y.Z
    bash bin/install --agent claude

The installer detects a plain local directory containing `skill-manifest.yml` (and `RELEASE.json` provenance) and installs directly from it. The recorded requested ref and resolved Git SHA come from the archive's `RELEASE.json`, so the installed pack still carries release provenance. Verify the downloaded archive against the published `SHA256SUMS` before installing.

Running the installer from a repository checkout likewise defaults to that checkout (its committed state); set `RUBY_AGENT_SKILLS_REPO` to install from a different source.

## Installed layout

The installer keeps the agent-visible skills at the target root:

    <agent-skill-root>/
    ├── rails-.../
    ├── ruby-.../
    └── .agentic-rails-pack/
        ├── INSTALLATION.json
        ├── skill-manifest.yml
        ├── ROUTING.md
        ├── AGENTS.md
        ├── docs/
        └── patterns/

The hidden support directory contains the manifest, routing contract, reusable patterns, and immutable installation provenance without polluting the agent's normal skill namespace.

## Verification

Verify an installed pack:

    ruby bin/skill-pack-verify --root ~/.claude/skills

Run the higher-level installation doctor:

    ruby bin/skill-pack-doctor --root ~/.claude/skills

The verifier checks:

- installation protocol;
- skill manifest SHA-256;
- routing-contract SHA-256;
- exact installed skill set;
- exact installed pattern set;
- recorded inventory counts;
- SHA-256 for every installed skill and pattern file.

A successful installation prints the source repository, requested ref, resolved Git SHA, and installed inventory.

## Doctor contract

`skill-pack-doctor` verifies the installation metadata, supported agent/scope values, exact recorded skill set, embedded verifier, and then runs the embedded integrity verifier. It is a local installation smoke test; it does not claim that a particular coding agent has loaded or executed a skill.

## Companion pack: react-agent-skills

React and TypeScript client skills live in [react-agent-skills](https://github.com/shubhamtaywade82/react-agent-skills), not in this pack. For a Rails + React application install both into the same agent:

    bash bin/install --agent claude
    npx skills add shubhamtaywade82/react-agent-skills -a claude-code

`rails-react-integration` names the react-agent-skills skill that owns each client-side concern (typed client, forms, CSRF/session in the browser, realtime, tests); `router/ROUTING.md` holds the full cross-stack table.

Name collisions in a shared agent skill root (last install wins):
- Eight skill names exist in both packs: `agent-workflow`, and seven deprecated in-pack React/TypeScript skills whose react-agent-skills replacements share their names (`react-architecture`, `react-component-engineering`, `react-data-fetching`, `react-testing-engineering`, `typescript-core-engineering`, `typescript-runtime-contracts`, `typescript-type-design`). Two other deprecated skills, `react-state-effects` and `react-accessibility-performance`, are replaced by differently named skills and do not collide. Install react-agent-skills after this pack, and again after every upgrade of this pack, so the replacements are the ones installed. The collisions end when the deprecated skills are removed (`docs/REACT_AGENT_SKILLS_MIGRATION.md`). The pinned list is `data/cross-pack/react-agent-skills.snapshot.yml`, checked by `test/cross_pack_contract_system_test.rb`.
- `agent-workflow` exists in both packs with different content, so one replaces the other. Until one pack renames it, keep whichever matches the repository you are working in, or install the packs at different scopes (`--scope project` for one of them).

## Operational rule

Treat installed skills as code. Review the source/ref before installation, pin a trusted ref for reproducibility, and verify the resulting installation before enabling it in a controlled agent benchmark.

## Retired skills

When skills are merged, the old name is recorded under `retired_skills` in `skill-manifest.yml` with the skill that absorbed it. Re-running the installer over an existing installation removes the retired directory and prints the replacement, for example:

    Removed retired skill rails-testing (merged into rails-test-engineering).

Update any project instructions that name a retired skill to use its replacement.

| Retired | Use instead |
|---|---|
| `rails-activerecord` | `rails-active-record` |
| `rails-controllers` | `rails-action-controller` |
| `rails-views` | `rails-action-view` |
| `rails-testing` | `rails-test-engineering` |
| `rails-best-practices` | `rails-architecture` |
| `rails-deployment` | `rails-release-engineering` |
