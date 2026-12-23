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
