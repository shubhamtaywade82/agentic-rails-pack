#!/usr/bin/env bash
# Deterministic verification entrypoint for agentic-rails-pack.
# Usage: bash scripts/agent-verification/run-validators.sh [fast|full]
# Exit codes: 0 = pass, 2 = verification failure, 1 = environment error.
set -euo pipefail

MODE="${1:-full}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

run() {
  echo ">>> $*"
  "$@"
}

case "$MODE" in
  fast)
    run ruby scripts/validate_skills.rb
    run ruby scripts/validate_patterns.rb
    ;;
  full)
    run ruby scripts/validate_skills.rb
    run ruby scripts/validate_patterns.rb
    run ruby scripts/validate_evals.rb
    run ruby scripts/audit_benchmark_quality.rb
    run ruby scripts/audit_corpus_quality.rb
    run bash bin/validate
    ;;
  *)
    echo "Unknown mode: $MODE (use fast|full)" >&2
    exit 1
    ;;
esac

echo "VERIFICATION: PASS ($MODE)"