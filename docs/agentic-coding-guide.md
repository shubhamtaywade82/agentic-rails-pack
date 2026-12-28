# Agentic Coding: Delegating Bigger Work Without Losing Control

**Research and implementation guide**  
**Research date:** 27 December 2026  
**Primary source:** Addy Osmani, “How to hand Claude Code bigger work” (26 December 2026)  
**Intended use:** Claude Code / Claude Duet workflows, coding-agent harnesses, Nexum, and local-model agent systems such as Ollama-based agents.

---

## Executive summary

The central idea across Addy Osmani’s recent articles is that coding agents become substantially more useful when they can **observe, execute, and verify** their own work. Giving an agent a bigger prompt is not enough. The repository, environment, checks, permissions, and review process must make the desired outcome observable and testable.

The practical shift is:

> Delegate an outcome, not a sequence of keystrokes. Give the agent the context and tools needed to reach that outcome, give it a reliable way to prove the result, and reserve human attention for product decisions and changes whose failure is costly.

The 26 December article presents 12 ways to do this. Its companion material supplies the deeper engineering rationale:

1. **Agentic verification:** tests, benchmarks, real application runs, and specifications become feedback loops the agent can use before a human reviews its work.
2. **Testing for coding agents:** checks need to be one-step, deterministic, fast, unambiguous, and diagnostic. Different test layers catch different classes of defects.
3. **Claude Code team verification:** verification needs independent guardrails; a change must not be allowed to weaken the checks that judge it.
4. **Ambitious delegation:** larger goals can expose capabilities that small ticket-by-ticket requests never test—but output volume without verification merely creates more unreviewed defects.

The resulting operating model is **ambitious delegation + executable acceptance criteria + independent verification + risk-based human approval**.

This guide consolidates the original 12 recommendations, the directly related articles, the supporting testing practices, implementation patterns for Rails/RSpec and full-stack systems, and a proposed mapping into an agentic SDLC harness.

## 1. Source map and chronology

The research follows the original post and the closely related material below. The original X page is not directly readable through every web client, so the complete text of the 26 December article was cross-checked against an indexed full-text mirror and a separate translation. Product-specific instructions were checked against current Claude Code documentation where available.

| Date | Source | Why it matters |
|---|---|---|
| 14 Oct 2026 | Addy Osmani — [Agentic Verification](https://addyo.substack.com/p/agentic-verification) | Establishes the verification-loop thesis and covers E2E, property-based, differential, and deterministic testing. |
| 16 Nov 2026 | Addy Osmani — [How the Claude Code team thinks about verification](https://claude.dev/blog/how-the-claude-code-team-thinks-about-verification/) | Shows how verification, review rules, diff-triggered reliability checks, and commit gates are applied in a real agent-heavy engineering workflow. |
| 2 Dec 2026 | Addy Osmani — [Your Ambition is your Agent’s Bottleneck](https://x.com/addyosmani/status/2128026328871952420) and [readable full-text mirror](https://www.techtwitter.com/articles/your-ambition-is-your-agent-s-bottleneck-2128026328871952420) | Explains why teams should question the size of tasks they delegate, while also increasing their ability to validate and decide what ships. |
| 15 Dec 2026 | Addy Osmani — [How I use Claude Code to build apps](https://threadreaderapp.com/user/addyosmani) (readable thread/article collection) | Gives a practical example of an agent using a real application, seeded state, deterministic controls, subagents, TLA+, worktrees, compaction, and automation. |
| 20 Dec 2026 | Addy Osmani — [Testing for coding agents](https://addyo.substack.com/p/testing-for-coding-agents) | Provides the clearest practical testing guide: test properties, E2E journeys, integration tests, TLA+, and a seven-step E2E-suite workflow. |
| 26 Dec 2026 | Addy Osmani — [How to hand Claude Code bigger work](https://x.com/addyosmani/status/2136723307953262903) and [full-text mirror](https://xitter.cf/addyosmani/article/2136723307953262903) | The primary article for this guide: 12 specific delegation and control techniques. |
| Current docs checked 27 Dec 2026 | [Claude Code best practices](https://code.claude.com/docs/en/best-practices), [skills](https://code.claude.com/docs/en/skills), [hooks](https://code.claude.com/docs/en/hooks), [auto mode](https://code.claude.com/docs/en/auto-mode-config), [scheduled tasks](https://code.claude.com/docs/en/routines), [PR preparation with /ship](https://code.claude.com/docs/en/ship-command) | Confirms current product mechanisms and important operational caveats. |

**Source-quality note:** The 26 December post is the primary source for the 12 tips. The full-text mirror is used because the X page itself can be inaccessible to crawlers. The official Substack articles and Claude Code documentation are preferred for the supporting technical principles and current feature behavior.

## 2. The central thesis: output is cheap; validated output is valuable

Osmani’s December 2 essay uses the transition from steam-powered factories to electric motors as an analogy. Replacing the engine without redesigning the factory layout does not unlock the full productivity gain. Teams can make the same mistake with agents: they use a new implementation engine but retain the old process of assigning small tasks, manually coordinating every step, and reviewing every line.

The essay argues that teams should consider what they would build if implementation were dramatically cheaper. But it also warns that unvalidated output scales into more low-quality output. The useful target is not simply ten times more code; it is **ten times more validated production**.

The article describes a practical ladder:

- **2×:** Do essentially the same work faster. Existing roles and processes remain mostly unchanged.
- **5×:** Change how work is coordinated and delegated. More parallel work becomes possible, so integration and dependency management become constraints.
- **10×:** Redesign the plan around agent capability. Verification and review capacity become major bottlenecks.
- **100×:** Reconsider the product or business model, not just the engineering workflow. The question becomes what is worth building when experimentation is much cheaper.

These multipliers are a thinking exercise, not delivery commitments or forecasts. The useful question is: *What would we attempt if implementation cost were one tenth of its current cost, and what evidence would we need before shipping it?*

**The governing rule:** increase delegation scope only as quickly as the strength of the verification and control system increases. Skipping task decomposition may be reasonable; skipping acceptance criteria, verification, or safety boundaries is not.

## 2.1 Complementary practices from “How I use Claude Code to build apps”

The 15 December article is a useful companion to the 26 December post. It shows how the principles work in a real application-building workflow and adds several ideas that are easy to overlook when focusing only on prompts and tests.

1. **Ask for the whole build and describe the experience.** Describe the desired user experience, quality bar, and product behavior rather than prematurely choosing frameworks or internal implementation details. Ask for a recording, preview, or runnable artifact where that makes the result easier to judge.
2. **Use one coordinator for meaningful parallel work.** A coordinator can delegate independent tasks to workers, collect their reports, and resolve integration issues. Avoid creating a large agent hierarchy by default; one agent is often enough.
3. **Make the application operable by an agent.** Add seeded data, deterministic random seeds, controllable clocks, test users, direct links to important states, and safe ways to exercise edge cases. For interactive apps, provide a browser, simulator, CDP, or API harness. The objective is to let the agent reproduce, inspect, and repeat behavior quickly.
4. **Make subjective decisions with artifacts.** A plan cannot settle every UX or visual judgment. Ask for a clickable prototype, preview page, screenshot, or short recording so a human can make the product decision based on something observable. For a new app, a navigable UI prototype can be refined before the production implementation is built.
5. **Use subagents with different context on purpose.** A side-task worker may need the full context. A reviewer should receive the code and the claims to test, but should not inherit the implementation agent’s assumptions. For broad sweeps, give workers bounded slices and require reproduction evidence; otherwise the coordinator may spend more time validating plausible but false bug reports.
6. **Use TLA+ for event-ordering failures.** The article’s game example found a state transition bug that ordinary automated play missed. The practical lesson is to model autosave, retries, leases, synchronization, and other transitions where the order of events matters. Reproduce important counterexamples in the real application.
7. **Use cloud and local execution together.** Cloud is useful for long-running work and parallel tasks. Local execution remains valuable when a task needs a GPU, VPN, simulator, local-only service, or accurate performance measurement. Protect the main branch and make required checks run in CI, because execution environments do not necessarily share the same local hooks or permissions.
8. **Treat local sessions as an inbox.** Use isolated worktrees for independent tasks and give each one its own ports, database, and test data. Ensure each worker starts from the intended base commit. Do not copy production secrets into new worktrees; use narrowly scoped test credentials and secret-management mechanisms.
9. **Make work resumable from repository artifacts.** Conversation summaries can lose rationale. Durable decisions, compatibility constraints, implementation notes, and next steps should live in versioned files or other persistent project records. A future session should be able to understand why a seemingly strange implementation detail exists without needing the original conversation.
10. **Improve the agent’s own environment.** When a repeated task requires a missing capability, build a reusable tool, skill, script, or workflow. Convert recurring prompts into scheduled jobs and repeated corrections into lint rules or tests. Review generated tooling before sharing it with the team.

These practices reinforce a key point: the best “prompt engineering” is often engineering the application and harness so the agent can observe and operate the system safely.

## 2.2 What the ambition essay adds to task planning

The 2 December essay is not a detailed Claude Code manual. It is a challenge to the way teams decide what to delegate. It suggests taking an existing estimate and asking what would have to change if the work needed to be completed much sooner. Its deliberately provocative “divide by 30” exercise is a way to expose hidden constraints—not a delivery estimate to promise to a team.

For example, a feature estimated at a quarter may contain only a small amount of implementation work; the larger constraints may be security review, partner coordination, unclear acceptance criteria, missing test environments, or a manual release process. An agent may reduce coding time without removing those organizational dependencies.

A useful planning exercise is therefore:

1. Identify the desired product result, not merely the current ticket list.
2. Ask what the 2×, 5×, 10×, and 100× versions of that result would look like.
3. Identify the new bottleneck at each level: implementation, coordination, verification, product decisions, customer adoption, or organizational constraints.
4. Choose the most ambitious version that can be checked safely.
5. Build the verification and review capacity required before increasing the number of parallel workers.
6. Ship only what users and owners have evidence to trust; stop or cut experiments that do not justify their ongoing cost.

This avoids confusing more generated output with more product value.

## 3. The 12 recommendations, explained

### 1. Teach the agent how to run and test the application

A green unit-test suite does not prove that the application boots, that its services connect, or that the feature works in a real running system. The agent needs a reproducible application-start and verification recipe.

A one-time setup task should teach the agent:

- Required runtime versions and dependency installation.
- Environment-variable names and safe test credentials (never production secrets).
- Database, cache, queue, and other service dependencies.
- The canonical start command and health/readiness checks.
- The test command and a minimal smoke flow.
- How to reach important pages, API endpoints, or application states.
- How to stop and clean up the environment safely.

In Claude Code, the article recommends `/run-skill-generator` followed by review of the generated skill and use of `/verify`. Current Claude Code documentation describes `/run`, `/verify`, and `/run-skill-generator`; the generated recipe is stored as a project skill so future sessions can reuse it. Treat the generated skill as executable team documentation: review it before committing it.

**Why it matters:** the agent no longer has to rediscover setup instructions in every session. More importantly, it can validate behavior in the running application rather than relying only on static checks.

**Portable equivalent for another harness:** create a versioned `verify` capability with deterministic setup, launch, health-check, browser/API interaction, evidence capture, and teardown steps.

### 2. Delegate the whole problem, not one symptom

“Fix this crash” encourages a local patch. “Investigate the crash reports, identify the most common root causes, reproduce and fix them, add regression tests, and report what access is still missing to make this a repeatable process” delegates the underlying problem.

The agent can only work with evidence it can access. Supply the relevant crash reports, logs, issue records, commits/releases, reproduction steps, telemetry, and repository context. If it cannot see the same evidence as the engineer, it will fill gaps with assumptions.

A useful progression is to raise the level of the request:

- “Fix this failing test” → “Find and eliminate the root causes of the flaky tests in this area.”
- “Fix this bug” → “Triage this bounded bug queue, reproduce each issue, fix it, and show evidence that it is resolved.”
- “Fix this crash” → “Reduce crashes from this component and identify the missing telemetry or access needed to maintain the improvement.”

Start in a bounded domain and inspect the first few changes carefully. Ask the agent what information, tools, or permissions would let it perform the task repeatedly without human intervention. This response is often a practical integration backlog.

**Important:** do not grant broad access merely because the agent asks for it. Convert each missing capability into a least-privilege decision, with an explicit read/write boundary and audit trail.

### 3. Describe the outcome, constraints, and proof; leave implementation choices open

Over-prescribing every action can prevent an agent from finding a better implementation path. For larger tasks, define:

1. The desired result.
2. The constraints and invariants that must remain true.
3. The acceptance criteria and measurement method.
4. The evidence the agent must report.

Then allow the agent to choose the implementation, unless a particular procedure is mandatory for compliance, deployment, data safety, or another reason.

A strong acceptance criterion is measurable. For example:

> Reduce the export time for 20,000 records below 100 ms, preserve the exact output contract, and keep all relevant checks green. Show baseline and final measurements, the benchmark command, and the output-equivalence evidence.

When a numeric goal is inappropriate, define a concrete oracle: a failing regression test, a screenshot, an expected API response, a before/after comparison, or an approved behavior specification.

**Avoid metric gaming:** state what must not change, too. A performance target is meaningless if the agent can meet it by returning incomplete data, skipping validation, or changing behavior. Pair each optimization target with correctness invariants.

### 4. Interview the user before a long-running task

A long task can fail because of one unasked product or architecture question. Ask the agent to inspect the repository first, then ask one question at a time, prioritizing decisions that change the design or acceptance criteria.

A good interview loop:

- Inspect the code and current behavior before asking questions.
- Ask the highest-impact unresolved question first.
- Include the agent’s current best guess and why it prefers it.
- Stop when remaining uncertainty no longer changes the implementation materially.
- Record the answers and decisions before planning or coding.

For decisions that emerge during implementation, maintain an `implementation-notes.md` file. Record deviations from the agreed plan, the reason, the risk, and the evidence. On resume, the agent must read that file before continuing.

For unfamiliar code, request a “blind-spot pass”: identify hidden assumptions, missing knowledge, unclear ownership, important failure paths, and decisions the user may not know to ask about.

### 5. Challenge conclusions with a fresh, isolated reviewer

An agent reviewing its own analysis can repeat the same assumptions that produced the original result. For important changes, use a fresh reviewer that did not participate in implementation and ask it to disprove the findings or break the running application.

A productive pattern is:

1. Agent A investigates and produces claims, proposed fixes, and evidence.
2. Agent B receives the relevant code and claims, but not Agent A’s entire implementation rationale.
3. Agent B attempts reproduction, adversarial input, edge-case testing, and counterexamples.
4. The coordinator retains only findings that survive validation, and records the commands and evidence.

This is more useful than asking several agents to independently produce large amounts of speculative review text. A fresh reviewer should be measured by confirmed findings, not by the number of findings it generates.

Use this pattern selectively. It adds cost and can create noisy or contradictory findings. It is best for security-sensitive changes, complex state transitions, concurrency, data migrations, and high-impact business rules.

For race conditions and distributed state transitions, consider model-checking the design with TLA+ before implementing the fix. The model can discover event orderings that ordinary example-based tests may miss. The model itself can still be wrong, so review its assumptions and reproduce important counterexamples against the real application.

### 6. Use a Stop hook to run checks before the agent declares completion

A Stop hook can run a verification command when the agent is about to finish. If the command fails, the agent receives the failure and can continue correcting the issue.

This works only when:

- The baseline checks are already passing, or known failures are explicitly recorded.
- The hook command is deterministic and reasonably fast.
- The hook’s required scope does not conflict with artificial file restrictions in the task prompt.
- Failure output is clear enough to guide the agent.
- There is a retry/stop policy so the agent cannot loop indefinitely.

Start with a fast verification tier—formatting, lint, type checks, focused tests, or a smoke check—and leave heavier system tests for a later gate or CI if necessary.

**Do not treat hooks as the only enforcement layer.** A tool hook may guard the agent’s normal edit operation but not necessarily every route by which files can be changed. Shell commands, scripts, alternate sessions, cloud workers, or CI execution contexts may have different coverage. Keep protected tests and release conditions enforced by CI, branch protection, permissions, and human review.

A hook is also not proof that the application is correct. It only proves that the configured checks passed. The quality of the checks remains the limiting factor.

### 7. Turn repeated corrections into durable rules or capabilities

If the same correction is needed twice, stop paying the repeated coordination cost. Convert it into the right durable mechanism:

- A short repository convention → `CLAUDE.md` or an equivalent project instruction file.
- A repeatable multi-step process → a skill or reusable workflow.
- A mechanical rule → a linter, formatter, static-analysis rule, or CI check.
- A defect class → a regression test or property test.
- Missing information → an integration to the required issue, log, design, or operational system.
- A dangerous action → a permission rule or policy gate, not just prose.

The article suggests keeping `CLAUDE.md` concise (around 200 lines as a rough heuristic) and putting longer procedures in skills. The current documentation similarly advises keeping always-loaded instructions short and moving team procedures into skills. Treat the line count as a heuristic, not a platform limit.

After a repeated mistake, ask: **“What would you have needed to see to get this right the first time?”** The answer may reveal an information-access problem rather than an instruction problem.

Periodically audit and remove stale or contradictory instructions, particularly when changing model families or updating the execution harness.

### 8. Define what autonomous operation may and may not do

Autonomous modes need explicit operational boundaries, just as a new engineer does. Define normal actions the agent may take, actions it should avoid, and actions that must be impossible without approval.

Distinguish three categories:

- **Allowed:** routine, reversible, scoped operations such as running tests or restarting an isolated development server.
- **Approval required:** actions with meaningful external side effects, such as pushing code, opening a PR, changing cloud infrastructure, or writing to shared systems.
- **Denied:** actions that must never happen in the task context, such as deleting protected data, force-pushing a protected branch, exposing secrets, or deploying to production without an explicit release gate.

Claude Code’s auto-mode configuration includes allow/soft-deny/hard-deny concepts, while the permissions system provides ask/deny controls. Current documentation makes an important distinction: a conversational instruction is not as strong as a configured permission boundary, and some auto-mode configuration belongs in user or managed settings rather than project settings. Check the current docs before configuring it.

**Security recommendation:** do not rely on natural-language instructions for irreversible actions. Enforce them in the harness, operating-system permissions, repository rules, cloud IAM, protected environments, and CI. Use least privilege and issue short-lived credentials only where required.

### 9. Run long work in the cloud or isolated worktrees

Long-running tasks do not need to occupy the developer’s laptop if the environment can be reproduced remotely. Cloud sessions can continue without the local machine remaining active. Parallel sessions can work on isolated repository copies or worktrees and report back to an orchestrator.

Use cloud execution when:

- The task is long-running and does not require local-only resources.
- The environment can be recreated safely.
- The task needs independent parallel work.
- The result can be reviewed asynchronously through commits, logs, artifacts, and tests.

Use local execution when the task requires a local GPU, VPN, device simulator, hardware, confidential local data, or a resource that cannot be reproduced remotely.

For parallel local work, isolate each worktree’s ports, database, temporary files, and test data. Otherwise one worker may accidentally verify against another worker’s server or database. Ensure each session starts from the intended base commit and that uncommitted changes are handled deliberately.

An orchestrator should coordinate a small number of meaningful workstreams, not create an org chart of agents. Use parallelism only when tasks have clear boundaries and can be integrated independently.

### 10. Automate recurring, boring maintenance

Repeated work is a candidate for scheduled automation when it is:

- Recurring or triggered by a real event.
- Narrowly scoped and easy to verify.
- Reversible or produces a draft artifact for review.
- Low-risk enough to run unattended under least privilege.

Good first examples include detecting flaky tests, checking documentation drift, triaging a bounded backlog, identifying unused code, or generating draft maintenance PRs.

A safe recurring workflow should report what it inspected, what it changed, what it could not verify, and why it skipped a proposed change. It should not create PRs just to demonstrate activity. A missing reproduction or weak verification signal should result in a no-op and a clear report.

Claude Code cloud scheduled tasks currently appear in the official documentation as a research-preview capability. They can run on schedules or supported triggers, use connected repositories/connectors, and consume the account’s usage. Actions through connected accounts may appear under the user’s identity. Confirm current plan availability, organization policy, connector scope, usage implications, and preview status before adopting them.

For a general-purpose agent harness, implement schedules and event triggers as an external scheduler invoking a scoped, auditable job—not as an infinite autonomous loop hidden inside a conversation.

### 11. Let the agent prepare a PR; retain the merge decision

The slowest part of a change can be the delivery tail: opening a PR, running CI, responding to review comments, fixing checks, and keeping the branch current. Claude Code’s `/ship` is designed to help prepare a PR, review it, and respond to failing checks and feedback. Current official documentation describes `/ship` and `/steward` behavior and supported code hosts.

Before running any PR automation:

- Inspect `git status` and the complete diff.
- Confirm the current branch and base branch.
- Remove temporary files and verify no secrets or private data are included.
- Confirm the checks and review policy that must pass.
- Disable auto-merge unless the repository’s release policy explicitly permits it.
- Keep branch protection enabled.

The preferred endpoint is a **ready-for-human-review PR**, not an automatically merged change. Human approval should remain mandatory for high-risk code and production releases. The agent’s review is useful evidence, not an independent substitute for accountable ownership.

### 12. Decide what you will review before opening the diff

For a large task, first ask the agent to summarize the result and its evidence:

- Which changes would be hardest or most expensive to reverse?
- Which checks were run for each important change?
- Which areas were not checked?
- What assumptions or decisions should the reviewer know about?
- Did the agent preserve any surprising legacy behavior for compatibility?
- Which claims are backed by direct evidence, and which are only reasoned estimates?

Then inspect the highest-risk areas first: authentication, authorization, payment and billing, sensitive-data handling, deletion, migrations, concurrency, external integrations, and shared abstractions that future code will depend on.

Use line-by-line review where the risk or unfamiliarity warrants it. For lower-risk changes, focus on the executable checks and evidence. If a review comment reveals a recurring failure mode, feed it back into a test, rule, capability, or policy so the next task benefits.

## 4. The verification system: what checks should an agent have?

The companion articles make the testing argument more precise. A useful agent-facing check should meet five conditions:

1. **One-step execution:** no manual setup, login, or undocumented sequence is required.
2. **Clear outcome:** the check exits with an unambiguous pass/fail result.
3. **Diagnostic failure:** it explains what failed, preferably with expected and actual values, a trace, or a reproducible example.
4. **Determinism:** repeated execution gives the same result for the same inputs and environment.
5. **Fast feedback:** the agent can run it often enough to use it during implementation rather than only at the end.

Start with formatting, linting, type checks, and builds. These checks are cheap and deterministic, but they cannot prove that the business behavior is correct. Add the right test layers.

| Layer | What it verifies | Good agent-facing design | Common limitation |
|---|---|---|---|
| Formatter / linter / type checker / build | Mechanical and structural correctness | One command, stable exit code, actionable diagnostics | Cannot establish product behavior or UX correctness |
| Unit tests | Local functions and domain rules | Explicit examples, boundary values, test-first red/green cycle | Agent may misunderstand the requirement in both code and test |
| Integration tests | Interaction between components such as API, database, queue, and cache | Use real Postgres/Redis or containers where practical; mock only external systems you cannot control | Mocks can hide real integration failures |
| End-to-end tests | Real user journeys through the running application | Seeded data, isolated test users, robust selectors, traces/screenshots, state-based waits | Slower, can be flaky, and only covers journeys that exist in the suite |
| Property-based tests | Invariants across generated inputs | State properties in plain language; generate broad inputs; preserve minimized counterexamples | A weak or incomplete property can be satisfied by incorrect implementations |
| Differential tests | New implementation preserves old behavior where intended | Run old and new systems on the same generated or sampled inputs; normalize irrelevant differences | Requires an available reference implementation and explicit approved differences |
| Formal methods / model checking | State machines, concurrency, retry, locking, and distributed protocol design | Model critical state transitions, inspect assumptions, check counterexamples, reproduce in code | A model can be wrong or fail to represent the implementation |
| Human review / product evaluation | Maintainability, security, UX, product value, architecture, and risk | Risk-based checklist with supporting evidence | Human attention remains finite and must be targeted |

### 4.1 Prevent the agent from proving its own misunderstanding

If the requirement says “10% off orders over $100,” the agent might interpret “over” as “at least,” implement `>= 100`, and write a test that confirms the same misunderstanding. The test is green but the requirement is wrong.

Provide explicit examples at boundaries:

- A $100 order receives no discount.
- A $101 order receives a 10% discount.

Ask the agent to write the test first and show that it fails before changing the implementation. For bug fixes, require a reproduction test that fails on the old behavior and passes after the fix.

Where possible, independently test the test: mutate the implementation deliberately or introduce a known incorrect behavior and confirm the check fails. Protect critical acceptance tests from being weakened or deleted by the same change they judge.

### 4.2 E2E tests are high-value delegation contracts

An E2E test describes what a user must be able to do without prescribing the internal implementation. This makes it particularly useful when delegating a large refactor or feature build.

Prioritize journeys that would wake someone up at night if they failed: sign-up, login, checkout, payment, account changes, data export, and important administrative flows. Add failure journeys such as payment decline, expired session, unavailable inventory, missing permissions, and retry after timeout.

Reliability practices:

- Seed known data at the start of each test.
- Give each test its own user and records.
- Run the app, database, and controlled dependencies in an isolated environment.
- Find UI elements by accessible role or label, not fragile CSS selectors.
- Wait for a real condition or confirmation, not a fixed `sleep`.
- Capture screenshots, traces, request logs, and the failed step.
- Treat flakiness as a defect in the test environment or test itself, not as normal noise.

A small number of robust E2E journeys is better than a huge suite that nobody trusts. Keep the full set in CI and a quick subset for the agent’s inner loop.

### 4.3 Property-based testing: write down what must always hold

Examples specify what should happen for chosen inputs. Properties specify constraints that should remain true across a wide range of inputs.

Useful categories include:

- **Round-trip:** encode then decode returns the original value.
- **Invariant:** balances, inventory, or counts never violate defined bounds.
- **Idempotency:** processing the same event twice has the same business effect as processing it once.
- **Consistency:** an optimized implementation matches a simple known-correct implementation.
- **Authorization:** no generated user/role combination can access a forbidden resource.
- **Date/time:** normalization and serialization preserve the intended instant and timezone semantics.

Do not stop at one property. For example, “cart total is never negative” would allow a broken implementation that always returns zero. Add a positive correctness property such as “with no discount, total equals the sum of each line item.” The domain owner must approve the properties; the agent can propose them but cannot be the sole authority for what is true.

### 4.4 Differential testing: preserve behavior during rewrites and migrations

When replacing an implementation, use the old implementation as a temporary oracle. Run both versions against the same inputs and compare the outputs.

This is especially useful when the written specification has drifted from production behavior. Users often rely on undocumented behavior, including edge cases and quirks. Differential testing surfaces those differences before the old implementation is removed.

A sound differential harness should:

1. Generate representative and randomized inputs.
2. Run old and new implementations with equivalent conditions.
3. Normalize only irrelevant differences such as non-semantic ordering or timestamps.
4. Record every intentional behavior change in an approved-differences file.
5. Fail on unexplained differences.
6. Preserve counterexamples as regression cases.

Do not normalize away meaningful differences. Normalization itself must be reviewed and tested.

### 4.5 TLA+ and formal checks for high-risk state machines

Use model checking when correctness depends on event ordering or concurrent actors: worker leases, retries, payments, idempotency, distributed locks, synchronization, and state transitions.

The model should name the states, transitions, invariants, and assumptions. Ask the model checker to find an event sequence that violates the invariants. Reproduce important counterexamples in the real implementation, then add code-level tests or assertions.

The formal model does not automatically prove the production implementation correct. Review the model, validate the assumptions, and confirm the implementation actually enforces the modeled rules. For most CRUD features this is unnecessary; reserve it for expensive-to-get-wrong behavior.

### 4.6 Review the verifiers, not just the code

The Claude Code team article adds a crucial control: verification rules should be independent of the change being reviewed. If a PR can modify the rule that judges that PR, the guardrail can be weakened together with the implementation.

Practical safeguards:

- Keep critical review policies and CI gates on a protected base branch or centrally managed configuration.
- Require human review for changes to tests, workflows, security policy, and release configuration.
- Bind verification evidence to the exact commit SHA tested.
- Do not accept a passing review for a commit that has since changed.
- Track false positives, missed incidents, reverts, and rejected PRs to evaluate the quality of reviewers and checks.
- Start new gates in observe/report mode before enforcing them, where appropriate.

## 5. Practical adaptation for Rails, RSpec, React, and full-stack repositories

The principles are language-agnostic, but a Rails/RSpec environment gives a useful concrete implementation.

### 5.1 A minimum verification ladder

Discover the repository’s actual commands first; do not invent commands or assume every project uses the same setup. A typical Rails ladder may look like this:

| Stage | Example verification | Purpose |
|---|---|---|
| Formatting / lint | Repository-configured RuboCop and frontend lint commands | Fast feedback on style and common defects |
| Static / dependency checks | Existing type checks, security scans, dependency audits | Detect structural and known-risk issues |
| Unit / domain | Focused RSpec model, service, policy, and PORO specs | Validate deterministic business rules |
| Request / integration | RSpec request specs against real test database services | Validate routes, authorization, serialization, and DB interaction |
| System / E2E | System specs with Capybara or the repository’s browser automation | Validate critical user journeys in the running application |
| Migration / compatibility | Differential checks against the current implementation | Detect behavior drift during rewrites or API migrations |
| Full CI | Complete test suite, build, security checks, and required review gates | Validate the complete change before merge |

Use the actual project’s canonical scripts and test configuration. If the project has no reliable single-command verification path, make building that path the first task before delegating a large feature.

### 5.2 RSpec practices that make agents more reliable

- **Use explicit examples and boundary cases.** Avoid vague prose-only requirements. Define exact expected values for thresholds, date boundaries, permissions, and monetary calculations.
- **Write the regression spec first.** Confirm it fails for the reported defect before implementing the fix.
- **Prefer real persistence for integration behavior.** A real test Postgres instance can reveal constraints, query, migration, transaction, and timezone problems that mocked persistence will not.
- **Use mocks at true external boundaries.** For payment providers or other systems that cannot safely run in tests, use provider test mode or a narrow adapter mock. Do not mock the application’s own database behavior merely to make tests easy.
- **Separate request and system responsibilities.** Request specs validate HTTP behavior and authorization contracts; system specs validate user journeys through the application.
- **Keep factories deterministic.** Explicit traits and stable time/ID behavior make failures easier for an agent to reproduce.
- **Control time deliberately.** Test time zones and daylight-saving transitions with explicit time helpers and known zones rather than relying on the developer machine’s local timezone.
- **Test authorization negatively.** Prove that unauthorized users cannot read, mutate, export, or delete another user’s records.
- **Test idempotency and retries.** Repeated webhooks, job retries, and duplicate requests must not repeat non-idempotent business effects.
- **Protect system-test oracles.** Agent changes to critical acceptance tests, fixtures, or CI policy should be separately reviewed; a passing suite is not useful if the agent can silently weaken the suite.

### 5.3 Rails-specific application verification skill

A repository-level `verify` skill should teach the agent how to:

1. Prepare the supported Ruby and Node versions.
2. Install dependencies using the project’s lockfiles.
3. Prepare the test database and any required services (for example Postgres, Redis, or a job processor).
4. Start the Rails API and frontend using the repository’s canonical commands.
5. Check readiness rather than sleeping for a fixed duration.
6. Run focused RSpec tests and the relevant full suite.
7. Execute one or more high-value browser or API journeys.
8. Capture command output, response bodies where safe, screenshots/traces, and the exact commit SHA.
9. Stop processes and clean up test data without touching non-test resources.

Never write real secrets into a committed skill. Use environment-variable names, secret-manager references, and disposable test credentials. The skill should fail closed when required configuration is missing.

### 5.4 Differential testing for major rewrites

For a Rails-to-Node service replacement, SDK rewrite, API migration, or serialization change, create a contract corpus and run both implementations with the same request/input set.

Compare:

- HTTP status and error semantics.
- Response schema, nullability, ordering, and pagination.
- Authentication and authorization behavior.
- Database writes and transaction outcomes.
- Timezone, decimal, rounding, and serialization behavior.
- Retry and idempotency outcomes.
- Error handling for malformed or boundary inputs.

Maintain an explicit list of approved changes. The new implementation should not be considered equivalent because its new tests pass; it should also explain every meaningful difference from the old behavior.

## 6. How to translate this into Nexum / an agentic SDLC ecosystem

The article is written for Claude Code, but most of its value is in the architecture around the model. A harness such as Nexum can implement the same ideas without depending on Claude-specific commands.

### 6.1 Recommended lifecycle

```mermaid
flowchart TD
    A[Outcome request] --> B[Repository and evidence discovery]
    B --> C[Clarify high-impact unknowns]
    C --> D[Delegation contract: goal, constraints, acceptance]
    D --> E[Plan and dependency graph]
    E --> F[Isolated implementation workers]
    F --> G[Executable verification loop]
    G --> H{Checks pass?}
    H -- No --> F
    H -- Yes --> I[Independent adversarial review]
    I --> J{High-risk or policy-sensitive?}
    J -- Yes --> K[Human review and approval]
    J -- No --> L[Prepare reviewable PR]
    K --> L
    L --> M[CI on exact commit]
    M --> N[Human merge / release decision]
    N --> O[Capture lessons as tests, skills, rules, or tools]
```

### 6.2 Capability mapping

| Agentic SDLC capability | Responsibility | Required contract / evidence |
|---|---|---|
| Intake and interview | Understand the outcome, identify unknowns, ask the highest-value questions | Approved objective, assumptions, decisions, non-goals |
| Context assembler | Gather repository facts, logs, crash reports, CI history, docs, issue context | Source provenance, commit/base SHA, freshness, access scope |
| Planner / orchestrator | Produce a dependency-aware plan and assign isolated tasks | Task IDs, ownership, touched paths, dependencies, acceptance checks |
| Execution worker | Implement a bounded task using permitted tools | Diff, test changes, implementation notes, tool/action log |
| Runtime/preview adapter | Start and interact with a real application or service | Reproducible start recipe, health checks, traces, screenshots, teardown |
| Verification registry | Store and run canonical checks | Command, environment, expected duration, deterministic status, diagnostics |
| Adversarial reviewer | Independently challenge implementation claims | Confirmed findings only, reproduction commands, evidence, severity |
| Policy and permission engine | Enforce allowed, approval-required, and denied operations | Explicit policies outside model-generated instructions; audit events |
| Evidence ledger | Bind results to the code that was checked | Commit SHA, check ID/version, run ID, exit status, artifact references |
| Risk gate | Route sensitive changes to human approval | Risk classification, evidence summary, required approver |
| PR/release coordinator | Prepare reviewable changes and track CI/review feedback | PR link, exact tested SHA, review checklist, no auto-merge by default |
| Learning loop | Turn repeated corrections and escaped defects into durable controls | New test/rule/skill/check plus owner and review history |
| Scheduler/event router | Run narrow recurring maintenance jobs | Trigger, scope, credentials, budget, no-op conditions, report |

### 6.3 Make verification a first-class object

Do not represent verification merely as free-form prompt text. Store each check as structured metadata. A minimal conceptual schema:

```yaml
id: rails-rspec-focused
purpose: Run focused RSpec coverage for a changed Rails area
command: bundle exec rspec <resolved-spec-paths>
working_directory: <repository-root>
timeout_seconds: 180
required_services:
  - postgres-test
expected_result:
  exit_code: 0
outputs:
  - stdout
  - stderr
  - junit_xml
  - coverage_summary
scope: local_and_ci
risk: low
mutable_by_task_agent: false
```

The exact fields should match the harness design. The important properties are that a check is discoverable, versioned, executable, diagnosable, and tied to a commit. The test oracle and its policy should not be silently mutable by the worker being judged.

### 6.4 Use an evidence ledger, not “the agent says it passed”

For every completed task, record:

- Repository and exact commit SHA.
- Task and acceptance-criteria IDs.
- Commands and verifier versions executed.
- Exit codes and relevant output/artifact locations.
- Screenshots, browser traces, benchmark reports, or differential-test summaries where applicable.
- Checks not run and reasons.
- Findings from independent review.
- Human approvals still required.

A green check against an earlier commit is not evidence for a newer commit. If the agent pushes new changes after review, rerun the affected gates against the new SHA.

### 6.5 Risk-tiered autonomy

| Risk level | Example | Suggested autonomy |
|---|---|---|
| Low | Docs, formatting, isolated refactor with strong tests | Agent can implement and verify; human reviews summary and diff selectively |
| Medium | API changes, shared abstractions, performance-sensitive code | Agent implements; focused E2E/integration and independent review required; human approves PR |
| High | Authentication, authorization, billing, migrations, sensitive data, concurrency | Restricted tools and paths; adversarial review; expanded tests; named human approval |
| Critical | Production data deletion, financial side effects, production deployment, irreversible infrastructure changes | Deny by default; explicit approval and a separate controlled release process |

This table is a suggested policy model, not a universal standard. Map it to the organization’s actual threat model and compliance requirements.

### 6.6 Use subagents deliberately

A practical default is one coordinator plus a small number of workers with clear responsibility. Add an independent reviewer only when risk or complexity justifies it. Give implementation workers enough context to do the job; give a reviewer a fresh perspective and the evidence needed to challenge it.

Use separate worktrees, test databases, service ports, artifact directories, and credentials for parallel tasks. A worker must not be able to accidentally validate against another worker’s environment.

### 6.7 Make the learning loop automatic

When a human corrects an agent or a defect escapes:

1. Classify the failure: missing context, unclear requirement, implementation bug, inadequate test, missing permission, or weak review.
2. Identify the cheapest durable prevention mechanism.
3. Add a regression test, invariant, skill, rule, integration, or policy.
4. Verify that the new control catches the original failure.
5. Record ownership and rationale.
6. Periodically remove stale instructions and obsolete controls.

Do not turn every correction into another paragraph in a global prompt. Prefer executable controls for mechanical and safety requirements; reserve prose for context, conventions, and judgment.

## 7. Copy-ready prompts

The following prompts are designed as starting points. Replace placeholders with repository-specific facts and commands. The agent must discover real commands rather than invent them.

### 7.1 Outcome-first delegation brief

```text
Claude, own the outcome described below. Do not reduce the task to a narrow implementation ticket unless the evidence shows that the broader outcome is unsafe or impossible.

OUTCOME
[Describe the user or business result.]

REPOSITORY AND SCOPE
[Repository, branch, relevant packages/services, known owners.]

CONTEXT AND EVIDENCE
[Relevant tickets, logs, crash reports, metrics, designs, prior commits, and available integrations.]

CONSTRAINTS AND INVARIANTS
[What must remain true. Include security, compatibility, performance, data integrity, and prohibited changes.]

ACCEPTANCE CRITERIA
[Observable, measurable conditions. Include boundary examples and expected outputs.]

VERIFICATION
Discover the repository's canonical checks. Add missing tests where justified. Run the application or service when runtime behavior matters. Report exact commands, results, and evidence. Do not claim a check passed unless it actually ran successfully.

AUTONOMY BOUNDARIES
You may: [reversible local actions].
Ask before: [external or shared side effects].
Never: [explicitly denied operations].
Do not merge, deploy, delete production data, or weaken protected checks.

WORKFLOW
First inspect the repository and evidence. Ask me one question at a time only when an unresolved decision materially changes the design or risk. Record decisions and implementation deviations in implementation-notes.md. Then plan, implement, verify, and prepare a reviewable PR.

FINAL REPORT
Summarize the outcome, changed areas, exact commit SHA, verification evidence, unverified areas, risks, decisions, and remaining human approvals. If the acceptance criteria are not met, report NO-GO and explain why.
```

### 7.2 Build the verification capability first

```text
Before implementing the requested feature, establish how this repository can be started and verified from a clean environment.

Inspect its runtime versions, lockfiles, environment-variable requirements, database and service dependencies, startup scripts, health endpoints, existing tests, and CI configuration. Do not expose or commit secrets.

Create or improve a repository-level verification skill that can:
- prepare an isolated test environment;
- start the required services and application;
- wait for readiness using a real health condition;
- run the fast checks and focused tests;
- exercise one important user/API journey;
- capture useful diagnostics and evidence;
- clean up safely.

Use existing repository conventions. Run the documented procedure twice from a clean state to prove it is reproducible. Review the generated skill for secret exposure, destructive commands, and assumptions before committing it. Report what remains impossible to verify and the missing access required.
```

### 7.3 Independent adversarial review

```text
Act as an independent reviewer. You did not implement this change and must not assume the implementation agent's conclusions are correct.

Review the stated requirements, diff, tests, and relevant running behavior. Try to disprove the implementation's claims. Focus on edge cases, authorization, data integrity, retries, concurrency, compatibility, and failure handling.

For every finding, provide:
- severity and affected behavior;
- the exact evidence or command that reproduces it;
- why the current tests did not catch it;
- the smallest safe remediation.

Do not report speculative findings as confirmed defects. Run the relevant code or tests wherever possible. If you cannot reproduce a claim, label it unconfirmed. Do not modify the implementation or weaken the checks.
```

### 7.4 Model-check a concurrency-sensitive design

```text
Before changing the implementation, model the relevant state machine.

Identify actors, states, transitions, retries, timeouts, leases, and externally visible side effects. State the invariants in plain language first. Create a small TLA+ model that explores plausible event orderings and look for counterexamples.

Explain every variable, action, assumption, and invariant. Deliberately introduce a known-bad transition and show that the model checker detects the violation. Then restore the model, reproduce important counterexamples in the real application, and translate the invariants into executable tests or assertions.

Do not claim the production code is formally verified merely because the model passes.
```

### 7.5 Review before reading the diff

```text
Before I inspect the diff, provide a review map:

1. Which changes are hardest or most expensive to reverse?
2. Which acceptance criteria does each change satisfy?
3. Which checks ran against the exact commit SHA, and what were their results?
4. Which areas were not checked, and why?
5. What assumptions, compatibility decisions, or legacy behaviors were preserved?
6. What changed in authentication, authorization, payments, data deletion, migrations, concurrency, or external integrations?
7. What should receive human review first?

Separate directly observed evidence from your own reasoning. Do not summarize a check as passing unless it actually ran.
```

### 7.6 Weekly maintenance task with a safe no-op path

```text
Inspect [one bounded maintenance area] for the period since the previous successful run.

Perform only the following task: [for example, identify and investigate the most unstable RSpec example that has no existing fix PR].

Reproduce the issue before changing code. Fix the root cause, add a regression check, and run the relevant tests repeatedly using the repository's established procedure. Open a draft PR only when the failure was reproduced and the evidence shows the fix is effective.

If you cannot reproduce the issue, lack required access, find no qualifying candidate, or cannot establish a reliable check, make no code change and report what you inspected and why you skipped.

Never merge, deploy, delete production data, or broaden the task. Report the exact commit, commands, artifacts, and remaining human decisions.
```

## 8. Common failure modes and safeguards

| Failure mode | Why it happens | Safeguard |
|---|---|---|
| Agent builds a plausible but wrong feature | Requirements and edge cases are underspecified | Interview first; explicit examples; product-owner-approved acceptance criteria |
| Agent writes code and tests that share the same wrong assumption | Both are generated from the same interpretation | Boundary examples, independent acceptance tests, mutation checks, E2E journeys |
| “All tests pass” but the app does not work | Only unit/static checks were run | Reproducible runtime skill and real app verification |
| Agent repeatedly reruns flaky tests | Unstable checks teach retry behavior rather than diagnosis | Treat flakiness as a defect; deterministic fixtures; condition-based waits |
| Stop hook traps the agent in a loop | Hook and task constraints conflict or baseline tests fail | Start from green baseline; scoped checks; bounded retries; clear failure messages |
| Agent changes the check instead of fixing the implementation | The verifier is mutable by the implementation task | Protected acceptance tests, CI policy, base-branch review rules, human review of test changes |
| Agent reports speculative review findings | Reviewer optimizes for volume rather than confirmed defects | Require reproduction evidence and severity; reject unconfirmed claims as findings |
| Parallel workers interfere with each other | Shared ports, DBs, files, or mutable branches | Isolated worktrees, per-worker databases and ports, explicit integration stage |
| Agent oversteps permissions | Prose instructions are mistaken for hard security controls | Permission engine, OS sandbox, IAM, branch protection, approval gates |
| Automation creates PR noise | Task lacks reproduction, stop conditions, or value threshold | Narrow recurring job, no-op conditions, draft PRs, evidence requirements |
| Large changes are reviewed line by line without prioritization | Reviewer lacks a risk summary | Review map, risk-based inspection, evidence ledger |
| Agent output grows faster than the ability to ship | Ambition increased but validation/review capacity did not | Increase test and review capacity before expanding delegation scope |

## 9. Suggested rollout plan

A practical adoption sequence is to establish reliable foundations before enabling many concurrent or unattended agents.

### Phase 1 — Make one repository self-verifying

- Select one representative repository.
- Document clean setup, test services, application launch, and teardown.
- Create one verification skill or equivalent runbook.
- Make the key checks one-command, deterministic, and diagnostic.
- Add one high-value E2E journey.
- Record baseline failures instead of hiding them.

**Exit condition:** a fresh worker can start the application and validate a representative change without undocumented manual intervention.

### Phase 2 — Delegate complete bounded outcomes

- Use an outcome/constraint/acceptance contract.
- Add the pre-task interview and `implementation-notes.md` pattern.
- Require test-first reproduction for bug fixes.
- Require the review map and evidence summary.
- Keep merge and production release decisions human-owned.

**Exit condition:** one agent can complete a meaningful feature or defect cluster and produce reproducible evidence for a human reviewer.

### Phase 3 — Add independent verification and risk controls

- Add a fresh adversarial reviewer for high-risk tasks.
- Protect critical tests and CI policy from task-level modification.
- Add permission and path restrictions for irreversible actions.
- Bind test and review results to commit SHAs.
- Add property or differential tests for suitable domains.

**Exit condition:** the harness can identify when an implementation is unverified, when a verifier was changed, and when human approval is required.

### Phase 4 — Parallelize and automate carefully

- Add isolated worktrees and per-worker environments.
- Use an orchestrator to delegate only independent tasks.
- Add a narrow scheduled maintenance workflow with a no-op path.
- Track PR acceptance, reverts, false positives, and escaped defects.
- Expand concurrency only when integration and verification capacity can handle it.

**Exit condition:** parallel execution increases accepted, verified changes—not merely the number of generated diffs or PRs.

## 10. Metrics that measure real agentic engineering progress

Avoid measuring success only by lines changed, tasks started, PRs opened, or tokens consumed. Better operational measures include:

- **Verified completion rate:** completed tasks with all required checks passing on the final commit SHA.
- **First-pass acceptance:** changes accepted without a human requesting substantive rework.
- **Defect escape rate:** defects discovered after merge or deployment that should have been caught by the verification system.
- **Revert rate:** merged agent-assisted changes that must be rolled back.
- **Flake rate:** repeated executions of the same check that produce inconsistent outcomes.
- **Review load:** human review time per accepted change, segmented by risk tier.
- **Confirmed reviewer precision:** actionable independent-review findings divided by total findings.
- **Verification coverage:** critical user journeys and invariants with automated checks.
- **Time to evidence:** elapsed time until a task produces trustworthy proof, not merely its first code diff.
- **No-op quality:** whether recurring automation correctly skips work when evidence is insufficient.

Track these by task type and risk level. A high raw task-completion rate is not useful if the accepted changes cause more regressions or require more review effort than they save.

## 11. What is portable, and what is Claude Code-specific?

| Pattern | Portable to Nexum/Ollama/other harnesses? | Claude Code-specific implementation examples |
|---|---|---|
| Outcome-first delegation | Yes | Prompt patterns in the article |
| Pre-task interview and decision log | Yes | Claude session workflow |
| App boot and runtime verification skill | Yes | `/run`, `/verify`, `/run-skill-generator` |
| Durable project instructions | Yes | `CLAUDE.md` |
| Reusable procedures loaded on demand | Yes, as skill/workflow modules | `.claude/skills/*/SKILL.md` |
| Test-on-completion gate | Yes | Stop hooks |
| Independent adversarial review | Yes | Subagents / background tasks |
| Scoped permissions and denied operations | Yes | Claude Code permissions and auto mode |
| Parallel isolated work | Yes | Cloud sessions, Projects, worktrees |
| Scheduled maintenance | Yes | Claude Code scheduled tasks / `/schedule` |
| PR preparation and review follow-up | Yes | `/ship`, `/steward`, Auto-fix |
| Human merge and release approval | Yes | Repository branch protection and review settings |

Do not copy Claude-specific commands into a different harness and assume the behavior exists. Implement the underlying capability through Nexum’s own tools, adapters, policies, and event model.

## 12. Final operating principles

1. Ask for the complete outcome, but make the agent prove the result.
2. Give the agent the same relevant evidence a competent engineer would need.
3. State constraints and invariants explicitly; leave implementation details open when they are not mandatory.
4. Make the application observable and controllable through reproducible tools.
5. Prefer fast, deterministic, diagnostic checks that the agent can run repeatedly.
6. Use multiple test layers; no single test suite proves everything.
7. Keep verification rules independent from the changes they judge.
8. Use fresh adversarial review for high-risk work, not as a source of unverified criticism.
9. Enforce safety with permissions and infrastructure, not prose alone.
10. Increase autonomy only when evidence, isolation, and recovery mechanisms are ready.
11. Keep the final merge, release, and irreversible decisions accountable to humans.
12. Turn repeated corrections and escaped defects into durable, tested improvements to the system.

The most useful question after every substantial task is:

> What did the agent need me to supply or decide that it could have discovered, verified, or remembered itself—and what is the smallest durable improvement that removes that dependency next time?

---

## References and further reading

### Primary material by Addy Osmani

1. [How to hand Claude Code bigger work — original X post](https://x.com/addyosmani/status/2136723307953262903) — 26 Dec 2026.
2. [How to hand Claude Code bigger work — readable full-text mirror](https://xitter.cf/addyosmani/article/2136723307953262903) — full 12-section text used for cross-checking.
3. [Agentic Verification](https://addyo.substack.com/p/agentic-verification) — 14 Oct 2026.
4. [How the Claude Code team thinks about verification](https://claude.dev/blog/how-the-claude-code-team-thinks-about-verification/) — 16 Nov 2026.
5. [Your Ambition is your Agent’s Bottleneck — original X post](https://x.com/addyosmani/status/2128026328871952420) — 2 Dec 2026.
6. [Your Ambition is your Agent’s Bottleneck — readable full-text mirror](https://www.techtwitter.com/articles/your-ambition-is-your-agent-s-bottleneck-2128026328871952420).
7. [How I use Claude Code to build apps — readable article/thread collection](https://threadreaderapp.com/user/addyosmani) — 15 Dec 2026.
8. [Testing for coding agents](https://addyo.substack.com/p/testing-for-coding-agents) — 20 Dec 2026.

### Claude Code product documentation

9. [Best practices for Claude Code](https://code.claude.com/docs/en/best-practices).
10. [Extend Claude with skills](https://code.claude.com/docs/en/skills).
11. [Hooks reference](https://code.claude.com/docs/en/hooks).
12. [Configure auto mode](https://code.claude.com/docs/en/auto-mode-config).
13. [Automate work with scheduled tasks](https://code.claude.com/docs/en/routines).
14. [Get a pull request ready with /ship and /steward](https://code.claude.com/docs/en/ship-command).

### Independent commentary and cross-checking

15. [Addy Osmani on testing for coding agents — Sulat analysis and example runs](https://news.sulat.com/2026/12/18/osmani-testing-agents/) — includes useful caveats about hook coverage and testing agent-generated checks.
16. [How to hand Claude Code bigger work — 52NLP translation](https://www.52nlp.cn/ainlp-815714c0ea4c0ee723ec) — used as a second cross-check of the 12 recommendations.

**Maintenance note:** Claude Code commands, permissions, cloud execution, and scheduled-task availability can change. Recheck the official documentation before copying product-specific configuration into a production repository. The architectural principles in this guide are intended to remain useful across agent frameworks.
