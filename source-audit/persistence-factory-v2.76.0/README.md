# Persistence/factory audit package — v2.76.0

This audit package contains the exact 72 Ruby code fences assigned to the RSpec persistence/factory execution lane in `RSPEC.md` v2.76.0.

## Files

- `persistence-factory-audit-v2.76.0.md` — findings, corrections, source-review scope, validation limits.
- `persistence-factory-manifest-v2.76.0.json` — machine-readable current source, line ranges, lane assignment, SHA-256 and complete snippet contents.
- `fences/fence-NNN.rb` — exact standalone extraction of each selected Ruby fence.
- `verify-persistence-factory-v2.76.0.py` — reproducible manifest, source-hash, lane-count and Ruby syntax verification.

## Verify from the extracted source-audit archive

Run:

```bash
python3 source-audit/persistence-factory-v2.76.0/verify-persistence-factory-v2.76.0.py
```

The verifier expects Ruby to be installed and checks source identity, extracted fence hashes, lane counts, and Ruby syntax. It does not run RSpec, boot Rails, create a database, or verify adapters.
