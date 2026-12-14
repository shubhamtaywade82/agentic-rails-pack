# Rails Skill Review Rubric (`rails-skills-v1`)

Used by `ci-agent artifact-review` runs over bounded `ReviewUnit` packages built by `bin/skill-review`.

## Assessment Dimensions

1. **Technical accuracy**: Ruby and Rails guidance matches documented semantics without factual errors.
2. **Framework compatibility**: Advice aligns with supported versions declared in `skill-manifest.yml` and `framework-drift.yml`; cite official `guides.rubyonrails.org` or `api.rubyonrails.org` evidence before claiming an API is deprecated.
3. **Architecture**: Responsibilities stay within clean Rails/OOP boundaries without imposing speculative abstractions.
4. **Ownership**: Scope matches the skill's declared boundary and avoids duplicating sibling packs (`react-agent-skills`, `node-agent-skills`).
5. **Activation quality**: Triggers and frontmatter description activate on the intended engineering tasks without colliding broadly.
6. **Implementation guidance**: Instructions give concrete, unambiguous execution steps an agent can follow deterministically.
7. **Verification quality**: Guidance requires deterministic tests (`RSpec`/`Minitest`), security checks, and evidence rather than prose claims.
8. **Security and reliability**: Authorization, tenant isolation, secrets redaction, and migration safety boundaries remain intact.
9. **Maintainability**: Concise, non-duplicative prose within line/token budgets.
10. **Evaluation coverage**: Core behavioral claims correspond to cases in `evals/`.

## Classification Rules

- Flag concrete defects with exact file paths, line ranges, and quoted verbatim evidence from the supplied unit files.
- Use `fixClass: "auto-low-risk"` only for typos, broken internal links, or unambiguous formatting fixes.
- Use `fixClass: "requires-human"` for security, database migrations, tenancy, framework API updates, or ownership changes.
