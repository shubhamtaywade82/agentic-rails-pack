#!/usr/bin/env python3
"""Extract and verify the eight browser/system RSpec fences from RSPEC.md."""
from __future__ import annotations
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]  # directory containing canonical RSPEC.md
DOC = ROOT / "RSPEC.md"
OUT = HERE / "fences"
EXPECTED = [58, 59, 60, 61, 62, 63, 64, 158]
DESCRIPTIONS = {
    58: "Checkout system journey",
    59: "Capybara/RSpec Rails driver selection",
    60: "Condition-based Capybara synchronization",
    61: "Accessible validation selector",
    62: "Independent named-session approval workflow",
    63: "Browser file upload and Active Storage persistence",
    64: "Failure-screenshot output configuration",
    158: "Sign-in page accessible controls",
}


def parse_fences(text: str):
    lines = text.splitlines()
    results = []
    i = 0
    index = 0
    while i < len(lines):
        if re.match(r"^\s*```ruby\s*$", lines[i]):
            index += 1
            start = i + 1
            end = start
            while end < len(lines) and not re.match(r"^\s*```\s*$", lines[end]):
                end += 1
            heading = next(
                (lines[k].strip() for k in range(i - 1, -1, -1)
                 if re.match(r"^#{1,6}\s+", lines[k])),
                "(no heading)",
            )
            code = "\n".join(lines[start:end]) + "\n"
            results.append({
                "fence": index,
                "source_start_line": start + 1,
                "source_end_line": end,
                "heading": heading,
                "code": code,
            })
            i = end + 1
        else:
            i += 1
    return results


def main():
    if not DOC.is_file():
        raise SystemExit(f"Missing canonical handbook: {DOC}")
    source = DOC.read_text(encoding="utf-8")
    all_fences = parse_fences(source)
    if len(all_fences) != 161:
        raise SystemExit(f"Expected 161 Ruby fences, found {len(all_fences)}")
    selected = [f for f in all_fences if f["fence"] in EXPECTED]
    if [f["fence"] for f in selected] != EXPECTED:
        raise SystemExit("Browser fence selection drifted")
    OUT.mkdir(parents=True, exist_ok=True)
    manifest = {
        "release": "2.77.0",
        "source": "RSPEC.md",
        "lane": "Browser/system",
        "method": "Ruby-fence index extraction from the canonical UTF-8 source",
        "total_rspec_ruby_fences": len(all_fences),
        "browser_fence_ids": EXPECTED,
        "runtime_status": "source-reviewed-and-syntax-checked; not browser/RSpec runtime executed",
        "fences": [],
    }
    for item in selected:
        target = OUT / f"fence-{item['fence']:03d}.rb"
        target.write_text(item["code"], encoding="utf-8")
        digest = hashlib.sha256(target.read_bytes()).hexdigest()
        proc = subprocess.run(["ruby", "-c", str(target)], capture_output=True, text=True)
        if proc.returncode:
            raise SystemExit(f"Syntax failed for fence {item['fence']}: {proc.stderr}{proc.stdout}")
        manifest["fences"].append({
            "fence": item["fence"],
            "description": DESCRIPTIONS[item["fence"]],
            "heading": item["heading"],
            "source_start_line": item["source_start_line"],
            "source_end_line": item["source_end_line"],
            "file": f"fences/{target.name}",
            "sha256": digest,
            "syntax_check": "passed with Ruby " + subprocess.run(
                ["ruby", "-e", "print RUBY_VERSION"], capture_output=True, text=True, check=True
            ).stdout,
        })
    (HERE / "browser-system-manifest-v2.77.0.json").write_text(
        json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    print(f"Total RSpec Ruby fences: {len(all_fences)}")
    print(f"Browser/system fences extracted and syntax-checked: {len(selected)}/{len(EXPECTED)}")
    print(f"Manifest: {HERE / 'browser-system-manifest-v2.77.0.json'}")


if __name__ == "__main__":
    main()
