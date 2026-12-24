# OpenStruct, Struct, and Data.define

Reference for the `ruby-data-types` skill. Load it on demand. The operating rules, invariants, and verification steps stay in the skill's `SKILL.md`.

## Purpose

Choose the right lightweight data container for a Ruby value and avoid
OpenStruct where it hides cost, mutability, or concurrency hazards.

## Decision rules

1. Prefer `Data.define` (Ruby >= 3.2) for immutable value objects with a
   fixed set of members. It gives equality, hashing, pattern matching, and
   keyword construction without mutable state.
2. Use `Struct` when a small mutable record with named members is genuinely
   needed, or when compatibility with older Ruby versions matters.
3. Use a real class when the value has invariants, behavior, or validation.
   A container is not a substitute for a domain object.
4. Avoid `OpenStruct` in application/domain code. It defines singleton
   methods at runtime, is slower, allocates more, and makes the object's
   shape depend on the data it has seen. Its equality and hashing semantics
   are weaker than `Struct`/`Data`.
5. `OpenStruct` is acceptable for short-lived scripting, CLI option bags,
   or adapter code where the keys are not known statically and the object
   is not shared across threads or persisted.
6. Do not pass `OpenStruct` across thread or Ractor boundaries; its
   dynamically defined methods are not a stable concurrency contract.
7. When serializing, prefer explicit `to_h`/member lists over relying on
   `OpenStruct`'s dynamic attribute set.

## Review checklist

- [ ] the container's mutability is deliberate
- [ ] equality and hashing semantics are tested
- [ ] no `OpenStruct` is used in a hot path or shared state
- [ ] JSON/serialization uses an explicit member list
