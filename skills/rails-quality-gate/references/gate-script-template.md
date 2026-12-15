# Gate Script Template

<!-- cd04-exempt: generated-artifact template for third-party repos; its argv
     (with gate-specific flags) is the template's product, not pack authority.
     Pack-managed repos resolve argv from agentic-rails-pack#commands.*. -->

Adapt this Bash template for the consuming Rails project. It standardizes
exit codes (0 pass, 2 violation, 1 environment) and wraps RuboCop, Brakeman,
bundler-audit, and the test suite behind one entrypoint with mode flags.

```bash
#!/usr/bin/env bash
set -uo pipefail

MODE="staged"
BASE_REF="origin/main"
FILES=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode=*)   MODE="${1#*=}"; shift ;;
    --base=*)   BASE_REF="${1#*=}"; shift ;;
    --files=*)  IFS=',' read -r -a FILES <<< "${1#*=}"; shift ;;
    *)          FILES+=("$1"); shift ;;
  esac
done

FAILED=0
fail_step() { echo "[FAIL] $1" >&2; FAILED=1; }
run_step() {
  local name="$1"; shift
  echo "==> [$MODE] $name" >&2
  if ! "$@"; then fail_step "$name"; fi
}

check_todo_ratchet() {
  local added removed
  added=$(git diff "$BASE_REF"...HEAD -- .rubocop_todo.yml 2>/dev/null | grep -c '^+[^+]' || true)
  removed=$(git diff "$BASE_REF"...HEAD -- .rubocop_todo.yml 2>/dev/null | grep -c '^-[^-]' || true)
  if (( added > removed )); then
    echo "BLOCKED: .rubocop_todo.yml grew (+$added / -$removed)." >&2
    return 1
  fi
}

case "$MODE" in
  edit)
    if (( ${#FILES[@]} > 0 )); then
      bundle exec rubocop --force-exclusion --max-offenses-per-cop=10 -- "${FILES[@]}"
      rc=$?
      if [ $rc -ne 0 ]; then exit 2; fi
    fi
    ;;
  staged)
    run_step "RuboCop (staged)" bundle exec rubocop --force-exclusion --parallel
    ;;
  pr|ci)
    run_step "Baseline ratchet" check_todo_ratchet
    run_step "RuboCop (full)" bundle exec rubocop --parallel
    if bundle info brakeman >/dev/null 2>&1; then
      if [ -f config/brakeman.baseline.json ]; then
        run_step "Brakeman (compare)" bundle exec brakeman -q -w2 --exit-on-warn --compare config/brakeman.baseline.json
      else
        run_step "Brakeman" bundle exec brakeman -q -w2 --exit-on-warn
      fi
    fi
    if bundle info bundler-audit >/dev/null 2>&1; then
      run_step "bundler-audit" bundle exec bundle-audit check --update
    fi
    run_step "Test suite" bundle exec rails test
    ;;
  *)
    echo "Unknown mode: $MODE (expected edit|staged|pr|ci)" >&2
    exit 1
    ;;
esac

if (( FAILED != 0 )); then
  exit 2
fi
exit 0
```

## Adaptation notes

- Replace `bundle exec rails test` with `bundle exec rspec` for RSpec projects.
- Add Flay, Reek, or ArchSpec as additional `run_step` entries when those
  tools are adopted.
- The `edit` mode is designed for agent PostToolUse hooks (<2s target).
- The `pr`/`ci` mode is the authoritative gate; git hooks and host hooks
  call the same script with different modes.
