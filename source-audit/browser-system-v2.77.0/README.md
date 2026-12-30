# Browser/system RSpec lane audit — v2.77.0

This package audits the eight primary browser/system Ruby fences in the canonical `RSPEC.md`: **58, 59, 60, 61, 62, 63, 64, and 158**.

## Contents

- `browser-system-manifest-v2.77.0.json` — source line ranges, headings, descriptions, extracted file names, and SHA-256 hashes.
- `fences/fence-*.rb` — exact Ruby-fence snapshots extracted from the canonical handbook.
- `test_browser_documentation_contract.py` — RED/GREEN regression checks for the corrected browser-test guidance.
- `extract_and_verify_browser_fences.py` — re-extracts the exact fences from the root `RSPEC.md` and syntax-checks them.
- `verify-browser-system.py` — verifies the source hashes and Ruby syntax, then runs the documentation regression checks.
- `audit-report-v2.77.0.md` — findings, upstream API evidence, and runtime limitations.

## Reproduce from a clean extraction

Run from this directory:

```bash
python extract_and_verify_browser_fences.py
python verify-browser-system.py
```

The scripts expect `RSPEC.md` at the package root, one directory above `source-audit/` when this folder is distributed in the source-audit ZIP.

## Validation boundary

These checks verify source identity, Ruby syntax, and documentation invariants. They do **not** run RSpec, Rails, Capybara, Selenium, Chrome, or a consuming application. Do not interpret them as browser runtime certification.
