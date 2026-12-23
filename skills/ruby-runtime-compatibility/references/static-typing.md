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
