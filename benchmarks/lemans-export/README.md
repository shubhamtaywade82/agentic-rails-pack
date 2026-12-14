# LeMans Export — Proof of LeMans Compatibility

This directory contains a working [LeMans](https://github.com/rails/lemans)
bench exported from the agentic-rails-pack evaluation corpus, proving that
the pack's evals can run under the official Rails AI evaluation harness.

## What it proves

- The pack's fixture → reference → test structure converts directly to
  LeMans's `environment.patch` → `solution.patch` → `verification_test.rb`
  format.
- Oracle (applies solution.patch) scores **1.0** on every task.
- Nop (does nothing) scores **0.0** on every task.
- The Docker sandbox builds and runs without model credentials for the
  oracle/nop bench proof.

## Key finding

LeMans 1.6.0's minitest reporter requires **Ruby 3.4+** inside the Docker
sandbox (it uses `it` as a first-class block parameter, a Ruby 3.4
feature). Use `FROM ruby:3.4-slim` in the environment Dockerfile.

## Running the bench proof

```bash
gem install lemans
cd benchmarks/lemans-export
lemans run --bench . --agent oracle   # every task must score 1.0
lemans run --bench . --agent nop      # every task must score 0
```

## Tasks exported

| Task | Source eval | Difficulty |
|---|---|---|
| `smallest-missing` | `evals/ruby-training/smallest-missing.yml` | easy |
| `power-of-two` | `evals/ruby-training/power-of-two.yml` | easy |

## Expanding the export

To export more tasks from the pack's corpus:

1. Copy the fixture stub and test to the LeMans `environment.patch` format
   (git diff from empty tree to fixture state).
2. Copy the reference test to `verification_test.rb`.
3. Generate `solution.patch` as a git diff from the stub to the reference
   solution.
4. Add `instruction.md` with YAML frontmatter (`name`, `description`,
   `difficulty`, `tags`) and the task prompt.

The ruby-training family (10 tasks) is the simplest starting point; the
Rails contract families require a Rails-capable Docker image.
