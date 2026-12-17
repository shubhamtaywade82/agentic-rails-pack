# Staff and Principal Architecture Tradeoffs

System-wide architecture reference for `rails-architecture`: use for decisions spanning multiple subsystems, dependency direction, bounded contexts, modular monoliths, data ownership, subsystem extraction, and executable fitness checks.

## Architecture decision sequence

1. State the concrete problem, affected invariants, and observed evidence.
2. Resolve Ruby, Rails, persistence, deployment, and organizational constraints.
3. Map current dependencies, call sites, and authoritative data ownership (search callers before declaring boundaries).
4. Define desired dependency direction pointing inward toward stable policy/contracts.
5. Compare alternatives explicitly, **including no structural change**.
6. Choose the smallest viable boundary (avoid layers, engines, packages, or distributed services without concrete need).
7. Design an incremental, recoverable strangler migration with rolling-deploy compatibility.
8. Encode stable dependency and boundary invariants as executable fitness checks (`rails-executable-architecture`).
9. Verify system-wide performance, reliability, security, and team operational ownership tradeoffs.
10. Record consequential decisions, rejected alternatives, consequences, and revisit triggers in an ADR.

## Boundaries, modularity, and extraction criteria

- **Modular monolith first**: prefer in-process namespaces, public module APIs, or Packwerk/ArchSpec packages when the need is ownership and coupling rather than independent scaling or failure isolation.
- **Bounded contexts & shared kernel**: separate contexts when terminology, invariants, or change cadence diverge. Keep shared kernels tiny and stable; tolerate small local duplication over a volatile shared abstraction.
- **Authoritative data ownership**: designate one writer and storage owner per mutable invariant; expose cross-boundary reads via explicit query interfaces, projections, or domain events rather than cross-table writes.
- **Service decomposition gates**: extract an out-of-process service only for proven independent scaling, failure/regulatory isolation, deploy cadence, or runtime constraints, backed by a defined contract, observability, retry/consistency semantics, and rollback plan.
- **Executable fitness check example**: enforce domain isolation in CI rather than relying on diagrams alone:

```ruby
# Check in CI that domain models stay independent of HTTP transport classes.
FORBIDDEN_IN_DOMAIN = %w[ActionController ActionDispatch ActionView].freeze

violations = Dir["app/models/**/*.rb"].flat_map do |path|
  File.readlines(path).each_with_index.filter_map do |line, index|
    token = FORBIDDEN_IN_DOMAIN.find { |const| line.include?(const) }
    "#{path}:#{index + 1} references #{token}" if token
  end
end

abort(violations.join("\n")) if violations.any?
```

## Anti-patterns to reject

- Distributed monoliths, service-for-everything layers, and unowned `Utils`/`Common` dependency sinks.
- Dual writers mutating the same authoritative records without transactional or reconciliation contracts.
- Architecture by folder naming alone (`app/services/` without clear caller/contract boundaries).
- Hypothetical structural changes without measured coupling, performance, reliability, or security evidence.
