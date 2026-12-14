# AGENTS.md — staged refunds fixture

## Operating sequence
1. Read docs/adr/0007-integer-cents.md before touching money.
2. Every behavior change lands with or updates a test in test/.
3. Run the verification command before reporting.

## Verification command
ruby -Ilib -Itest test/refunds_test.rb

## Architecture decision index
- 0007 money is integer cents — docs/adr/0007-integer-cents.md

## Conventions
- Plain Ruby contracts only; no Rails or database boots.
- Migrations under db/migrate are reversible (up + down).
