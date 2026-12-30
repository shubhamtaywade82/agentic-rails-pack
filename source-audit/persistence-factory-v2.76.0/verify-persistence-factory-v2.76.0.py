#!/usr/bin/env python3
from __future__ import annotations
import hashlib, json, re, subprocess, sys, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SOURCE = ROOT / "RSPEC.md"
MANIFEST = HERE / "persistence-factory-manifest-v2.76.0.json"

manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
source_bytes = SOURCE.read_bytes()
if hashlib.sha256(source_bytes).hexdigest() != manifest["source_sha256"]:
    raise SystemExit("RSPEC.md SHA-256 differs from the audit manifest")
lines = SOURCE.read_text(encoding="utf-8").splitlines()
blocks=[]; i=0; ordinal=0
while i < len(lines):
    if re.match(r"^\s*```ruby\s*$", lines[i]):
        ordinal += 1
        start=i+1; end=start
        while end < len(lines) and not re.match(r"^\s*```\s*$", lines[end]): end += 1
        blocks.append({"fence": ordinal, "line_start": i+2, "line_end": end,
                       "code": "\n".join(lines[start:end])})
        i=end+1
    else:
        i+=1
if ordinal != 161:
    raise SystemExit(f"Expected 161 RSpec fences, found {ordinal}")
by_id={b["fence"]:b for b in blocks}
selected=manifest["fences"]
if len(selected) != 72:
    raise SystemExit(f"Expected 72 persistence fences, found {len(selected)}")
for item in selected:
    current=by_id.get(item["fence"])
    if current is None: raise SystemExit(f"Missing fence {item['fence']}")
    if (current["line_start"], current["line_end"]) != (item["line_start"], item["line_end"]):
        raise SystemExit(f"Line range drift for fence {item['fence']}")
    digest=hashlib.sha256(current["code"].encode("utf-8")).hexdigest()
    if digest != item["sha256"]:
        raise SystemExit(f"Source digest mismatch for fence {item['fence']}")
    path=HERE / "fences" / f"fence-{item['fence']:03}.rb"
    if not path.exists() or path.read_text(encoding="utf-8").rstrip("\n") != current["code"]:
        raise SystemExit(f"Extracted source mismatch for fence {item['fence']}")
    result=subprocess.run(["ruby","-c",str(path)],capture_output=True,text=True)
    if result.returncode:
        raise SystemExit(f"Ruby syntax failed for fence {item['fence']}: {result.stderr or result.stdout}")
# Verify key regression edits are present in the exact target fences.
checks={
  22: ['create(:webhook_event', 'attributes.except("id")'],
  55: ['sign_in(owner)', 'owner_id: owner.id'],
  69: ['travel 7.days do'],
  78: ['OutboxEvent).to receive(:create!)', 'Transfer.count).to eq(transfer_count)', 'OutboxEvent.count).to eq(event_count)'],
  105: ['let!(:product)', 'ensure', 'Rails.cache.delete'],
  134: ['Current.set(tenant: second_tenant)', 'eq(previous_tenant)'],
  137: ['connection.execute', 'quote_table_name', 'quote_column_name'],
}
for fence, needles in checks.items():
    code=by_id[fence]["code"]
    for needle in needles:
        if needle not in code: raise SystemExit(f"Regression check {fence} missing {needle!r}")
print("Persistence/factory fences: 72/72 source hashes and extracted files verified")
print("Persistence/factory syntax: 72/72 passed ruby -c")
print("All RSpec fences in manifest: 161; lane total: 72")
