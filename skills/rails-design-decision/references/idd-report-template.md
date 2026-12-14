# IDD Report Template

Fill out for every S2 or S3 scope task before implementation begins.

```markdown
# IDD-<TICKET-ID>: <Short Imperative Title>

**Scope Tier:** S2 | S3
**Architecture Classification:** Vanilla Rails | Disciplined Layered | Custom/Modular | Mixed (Tie-breaker rule #N applied)
**Related ADRs:** ADR-0001, ...

## 1. Problem, Acceptance Criteria, and Non-Goals

**Behavioral Outcome:** <Exact observable user/API outcome>
**Non-Goals:** <Explicitly excluded work — prevents scope creep>

## 2. Reuse-First Investigation Inventory

**Existing Code Extended:**
- <Model#method> — reused (found via LSP find-references)
- <Concern> — extended, not duplicated
- <Gem> — leveraged (checked Gemfile.lock first)

**Why New Files Are Required (if any):**
<Justify against Principle of Least Power and Deep Modules — what
complexity does this remove that a method on an existing model cannot?>

## 3. Design and Rejected Alternatives

**Chosen Approach:**
<Concise data flow, ownership, and error-surfacing strategy>

**Rejected Alternative A:** <Name it>
<Concrete reason: what specific failure mode or cognitive-load cost
made this worse than the chosen approach>

**Rejected Alternative B:** <Name it>
<Concrete reason>

## 4. Risk, Data, and Safeguard Checklist

**Schema / Migration Safety:**
- [ ] Migration is reversible (up and down both defined)
- [ ] strong_migrations compliant (no destructive operation on live tables)

**Performance / IO:**
- [ ] Eager-loading plan (includes/strict_loading)
- [ ] Indexes added where the query plan requires them
- [ ] Batching for large-table operations (find_each)

**Safeguards Preserved:**
- [ ] Authorization checks intact
- [ ] Database transactions wrap multi-model writes
- [ ] Idempotency guards for retryable operations
- [ ] Rate limits and nil checks survived the refactor

## 5. Verification Plan

**Mechanical Gates:**
- bin/rails-quality-gate --mode=pr

**Behavioral Tests:**
- <Exact request/system spec names proving the happy path>
- <Exact edge/failure case specs proving negative paths>

**Sign-off:**
- Reviewed by: <name>
- Date: <date>
- Revision cycle: <1 or 2 (max 2 before escalation)>
```
