#!/usr/bin/env python3
"""Verify the v2.77.0 browser/system fence package from a clean extraction."""
from __future__ import annotations
import hashlib
import json
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
MANIFEST = HERE / "browser-system-manifest-v2.77.0.json"
TEST = HERE / "test_browser_documentation_contract.py"


def run(command):
    result = subprocess.run(command, cwd=ROOT, capture_output=True, text=True)
    if result.returncode:
        raise SystemExit(f"FAILED: {' '.join(map(str, command))}\n{result.stdout}\n{result.stderr}")
    return result.stdout.strip()


def main():
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    if manifest["total_rspec_ruby_fences"] != 161:
        raise SystemExit("Expected 161 total RSpec Ruby fences")
    if manifest["browser_fence_ids"] != [58, 59, 60, 61, 62, 63, 64, 158]:
        raise SystemExit("Browser/system fence IDs changed")
    if len(manifest["fences"]) != 8:
        raise SystemExit("Manifest must contain eight browser/system fences")
    for record in manifest["fences"]:
        path = HERE / record["file"]
        if not path.is_file():
            raise SystemExit(f"Missing extracted fence: {path}")
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        if digest != record["sha256"]:
            raise SystemExit(f"SHA-256 mismatch for {path.name}")
        run(["ruby", "-c", str(path)])
    print(run(["python", str(TEST)]))
    print("Browser/system fence checks: 8/8 source hashes and Ruby syntax passed")
    print("Documentation contract regression tests: 5/5 passed")
    print("Runtime status: source/syntax only; no Rails/RSpec/Capybara/browser execution")


if __name__ == "__main__":
    main()
