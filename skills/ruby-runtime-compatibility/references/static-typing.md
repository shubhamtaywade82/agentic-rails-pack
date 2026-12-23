# Static typing end-to-end

Load this when a repository uses or considers RBS, Steep, Sorbet, or another Ruby type checker.

## Tool availability and setup

- Verify that type tooling is installed and configured before adding annotations. Do not assume RBS, Steep, Sorbet, or Prism is available.
- Check for `sig/`, `.rbs` files, `Steepfile`, Sorbet configuration, or project-specific type tasks.
- Run type checks with the same Ruby version as the application and CI.

## Gradual typing strategy

- Start at public APIs and boundaries where type errors are most valuable.
- Add types to domain objects and service contracts before low-level helpers.
- Keep untyped code isolated and avoid partial annotations that obscure intent.
- Prefer incremental adoption over repository-wide typing in one change.

## Runtime alignment

- Types are a development aid, not a runtime guarantee. Keep annotations aligned with actual behavior.
- Validate type assumptions with tests, especially for dynamic dispatch, metaprogramming, and framework-generated methods.
- Update type signatures when behavior changes; stale signatures are worse than no signatures.

## CI and workflow

- Run the type checker in CI with the same Ruby version and dependency set as the application.
- Fail CI on type errors only after the baseline is clean; track known gaps explicitly.
- Keep type-check runtime acceptable; avoid making type checks the slowest gate.

## Review checklist

- [ ] type tooling is actually configured
- [ ] annotations match runtime behavior
- [ ] type checks run in CI
- [ ] typing scope is justified
- [ ] dynamic/metaprogramming boundaries are handled

## Tool selection and setup

- RBS: Ruby's standard type signature format; use `rbs` and `steep` for checking.
- Steep: type checker for RBS; configure with `Steepfile` and target directories.
- Sorbet: RBI-based type checker; use `sorbet` and `tapioca` for gem RBI generation.
- Prism: modern parser; useful for tooling but not a type checker by itself.
- Verify tool versions match the Ruby version and CI environment.

## Signature design

- Write signatures for public APIs and boundaries first.
- Keep signatures readable; avoid over-annotating internal helpers.
- Use generics and union types sparingly and only when they clarify contracts.
- Update signatures when behavior changes; stale signatures are worse than none.

## Dynamic and metaprogramming boundaries

- Type checkers struggle with `method_missing`, `define_method`, and runtime-generated methods.
- Use explicit interfaces, delegation, or documented contracts at these boundaries.
- Add tests for dynamic behavior; do not rely on types alone.
- Isolate metaprogramming in small, well-tested modules.

## CI and developer workflow

- Run type checks in CI with the same Ruby version and dependency set.
- Keep type-check runtime acceptable; cache results where supported.
- Track known type errors explicitly rather than ignoring them.
- Make type checking part of the change review, not an afterthought.

## Failure modes

- Assuming a type tool is installed or configured.
- Letting signatures drift from behavior.
- Over-annotating low-value code.
- Ignoring dynamic boundaries.
- Treating type checks as proof of correctness.

## Verification

- Run the type checker locally and in CI.
- Run focused tests for typed boundaries.
- Review generated RBI/RBS files for accuracy.
- Disclose known type gaps.
