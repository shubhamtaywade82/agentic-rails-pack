#!/usr/bin/env python3
"""Re-extract and syntax-check the 38 Rails-lane RSpec fences from RSPEC.md."""
from __future__ import annotations
import json, re, subprocess, tempfile
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
DOC = ROOT / "RSPEC.md"
MANIFEST = Path(__file__).with_name("rails-lane-v2.75.0.json")
text = DOC.read_text(encoding="utf-8")
lines = text.splitlines()
blocks=[]; i=0
while i < len(lines):
    if not re.match(r"^\s*```ruby\s*$", lines[i]):
        i += 1; continue
    start=i+1; end=start
    while end < len(lines) and not re.match(r"^\s*```\s*$", lines[end]): end += 1
    blocks.append("\n".join(lines[start:end]) + "\n")
    i=end+1
manifest=json.loads(MANIFEST.read_text(encoding="utf-8"))
assert len(blocks)==manifest["ruby_fence_total"], (len(blocks), manifest["ruby_fence_total"])
with tempfile.TemporaryDirectory(prefix="rails-rspec-lane-") as tmp:
    tmp=Path(tmp)
    errors=[]
    for item in manifest["blocks"]:
        fid=item["fence"]
        code=blocks[fid-1]
        import hashlib
        actual=hashlib.sha256(code.rstrip("\n").encode("utf-8")).hexdigest()
        if actual != item["sha256"]:
            errors.append((fid,"source hash mismatch")); continue
        target=tmp/f"fence-{fid:03d}.rb"
        target.write_text(code,encoding="utf-8")
        result=subprocess.run(["ruby","-c",str(target)],capture_output=True,text=True)
        if result.returncode:
            errors.append((fid,result.stderr or result.stdout))
    if errors:
        raise SystemExit(f"Rails-lane verification failures: {errors}")
print(f"PASS: {len(manifest['blocks'])} Rails-lane fences extracted, source hashes verified, Ruby syntax valid.")
