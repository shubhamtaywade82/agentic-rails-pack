#!/usr/bin/env python3
"""First-pass lexical routing for Ruby fences in RSPEC.md.

This is a conservative marker-based triage aid, not a dependency resolver or
proof that a snippet is independently executable.
"""
from __future__ import annotations

import json
import re
import sys
from collections import Counter
from pathlib import Path

DOC = Path(sys.argv[1] if len(sys.argv) > 1 else "/mnt/data/RSPEC.md")
TEXT = DOC.read_text(encoding="utf-8")
LINES = TEXT.splitlines()

PATTERNS = [
    ("Browser/system", re.compile(
        r"capybara|\bvisit\b|click_(?:button|link)|fill_in|select\(|within\(|"
        r"page\.(?:has|find|click|visit)|have_current_path", re.I)),
    ("Persistence/factory", re.compile(
        r"factorybot|\bcreate(?:_list)?\s*\(|\bbuild(?:_stubbed)?\s*\(|"
        r"\binsert_all!?\b|\bactiverecord\b|\bapplicationrecord\b|\breload\b|"
        r"\btransaction\b|\bmodel\.count\b|\buser\.save\b|\bconnected_to\b|\bconnection\b", re.I)),
    ("Rails/Active Support", re.compile(
        r"\brails\b|active_support|\bi18n\b|time\.zone|travel_to|file_fixture|"
        r"have_enqueued_(?:job|mail)|action_controller|action_dispatch|active_job|"
        r"action_mailer|graphql::|\btype:\s*:(?:model|request|job|mailer|controller|system|channel)", re.I)),
    ("External tooling/Appraisal", re.compile(
        r"webmock|stub_request|vcr\.|propcheck|simplecov|appraisal|mutant", re.I)),
    ("Process/filesystem/CLI", re.compile(
        r"open3|stringio|tempfile|tmpdir|rake|file\.write|file\.read|stdout|stderr|stdin", re.I)),
]

blocks = []
i = 0
fence_index = 0
while i < len(LINES):
    if not re.match(r"^\s*```ruby\s*$", LINES[i]):
        i += 1
        continue

    fence_index += 1
    start = i + 1
    end = start
    while end < len(LINES) and not re.match(r"^\s*```\s*$", LINES[end]):
        end += 1
    code = "\n".join(LINES[start:end])
    lane = next((name for name, pattern in PATTERNS if pattern.search(code)),
                "RSpec Core/Ruby-only candidate")
    heading = next((LINES[k].strip() for k in range(i - 1, -1, -1)
                    if re.match(r"^#{1,6}\s+", LINES[k])), "(no heading)")

    kind = None
    if lane == "RSpec Core/Ruby-only candidate":
        has_rspec_syntax = bool(re.search(r"\bRSpec\.|\bRSpec\s*\.|\bdescribe\b|\bcontext\b|\bit\s*[ (]", code))
        has_expectation = bool(re.search(r"\bexpect\s*(?:\(|\{)", code))
        if has_rspec_syntax and has_expectation:
            kind = "RSpec spec block"
        elif has_rspec_syntax:
            kind = "RSpec configuration/DSL fragment"
        elif has_expectation:
            kind = "RSpec expectation fragment"
        else:
            kind = "Ruby helper/class or matcher fragment"

    blocks.append({
        "fence": fence_index,
        "line_start": start + 1,
        "line_end": end,
        "heading": heading,
        "primary_lane": lane,
        "core_subtype": kind,
        "requires": re.findall(r"require\s*[ (][\"']([^\"']+)", code),
        "has_class_or_module_definition": bool(re.search(r"^\s*(?:class|module)\s+[A-Z]", code, re.M)),
    })
    i = end + 1

lanes = Counter(block["primary_lane"] for block in blocks)
subtypes = Counter(block["core_subtype"] for block in blocks if block["core_subtype"])
expected = {
    "RSpec Core/Ruby-only candidate": 33,
    "Rails/Active Support": 37,
    "Persistence/factory": 73,
    "Browser/system": 10,
    "External tooling/Appraisal": 4,
    "Process/filesystem/CLI": 4,
}
if len(blocks) != 161 or dict(lanes) != expected:
    raise SystemExit(f"Triage drift: total={len(blocks)} lanes={dict(lanes)}")

payload = {
    "source": str(DOC),
    "method": "ordered lexical marker classification; not dependency resolution",
    "ruby_fence_total": len(blocks),
    "primary_lane_counts": dict(lanes),
    "core_candidate_subtypes": dict(subtypes),
    "blocks": blocks,
}
output = DOC.parent / "source-audit" / "rspec-fence-triage-v2.62.0.json"
output.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
print(f"Ruby fences: {len(blocks)}")
for name, count in lanes.items():
    print(f"{name}: {count}")
print("Core subtypes:", dict(subtypes))
print(f"Wrote {output}")
