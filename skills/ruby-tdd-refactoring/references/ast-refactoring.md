# AST-based refactoring

Load this when a change proposes mechanical transformations using parser or AST tooling.

## Tool availability

- Verify that a suitable parser/transformation tool is installed and configured before proposing AST-based refactoring. Do not assume `parser`, `rubocop-ast`, `syntax_tree`, `prism`, or project-specific tooling exists.
- Check the repository's Ruby version, Gemfile, and existing tooling configuration.
- Prefer repository-approved tools over introducing new dependencies.

## Safe mechanical transformations

- Keep transformations small, reviewable, and reversible.
- Preserve behavior; verify with tests after each transformation.
- Do not combine mechanical refactoring with feature changes in the same step.
- Record the exact command or script used for reproducibility.

## Transformation boundaries

- AST tools can rename, extract, inline, or restructure syntax, but they do not understand domain intent.
- Review generated code for readability, naming, and architecture; mechanical correctness is not design quality.
- Avoid transformations that obscure intent or create surprising control flow.

## Verification

- Run focused tests after each transformation.
- Compare diffs carefully for unintended changes.
- Use static analysis and formatters to catch syntax and style regressions.
- Disclose any unverified transformations.

## Review checklist

- [ ] parser/transformation tool availability is verified
- [ ] transformation is small and reviewable
- [ ] behavior is verified after each step
- [ ] design intent is preserved
- [ ] generated code is readable

## Tool selection

- `parser` / `rubocop-ast`: mature, widely used, good for RuboCop-style node inspection and rewrites.
- `syntax_tree`: useful for formatting and AST manipulation with a different node model.
- `prism`: modern Ruby parser with precise source locations; verify version compatibility.
- `rubocop` cops: can automate some rewrites, but review every change.
- Repository-specific codemods: prefer when the project already has them.

## Common transformations

- Rename constants, methods, or variables consistently.
- Extract methods or classes when a stable boundary exists.
- Inline trivial wrappers or temporary variables.
- Convert conditionals to guard clauses only when readability improves.
- Update deprecated APIs in bulk when behavior is preserved and tests cover the change.

## Safety guards

- Never run an AST transformation on a dirty or uncommitted tree.
- Limit scope to one transformation type per commit.
- Keep a baseline test run before and after.
- Review generated code for naming, formatting, and architecture.
- Avoid transformations that touch metaprogramming, dynamic dispatch, or reflection.

## CI and automation

- Run the transformation in CI or a local script with a dry-run mode first.
- Record the exact command, tool version, and commit range.
- Fail CI if the transformation produces unformatted or invalid code.
- Keep transformation scripts versioned and tested.

## Failure modes

- Assuming a parser exists or supports the Ruby version.
- Applying a transformation that changes semantics subtly.
- Combining mechanical edits with feature work.
- Losing provenance for generated changes.
- Overusing AST tools to avoid design decisions.

## Verification

- Run focused tests after each transformation.
- Compare diffs carefully for unintended changes.
- Use static analysis and formatters to catch syntax and style regressions.
- Disclose any unverified transformations.
