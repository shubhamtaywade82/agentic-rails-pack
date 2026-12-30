#!/usr/bin/env python3
"""Regression checks for browser/system guidance in RSPEC.md."""
from pathlib import Path
import re
import unittest

DOC = Path(__file__).resolve().parents[2] / "RSPEC.md"
TEXT = DOC.read_text(encoding="utf-8")
LINES = TEXT.splitlines()


def ruby_fences():
    fences = []
    i = 0
    while i < len(LINES):
        if re.match(r"^\s*```ruby\s*$", LINES[i]):
            start = i + 1
            j = start
            while j < len(LINES) and not re.match(r"^\s*```\s*$", LINES[j]):
                j += 1
            fences.append("\n".join(LINES[start:j]))
            i = j + 1
        else:
            i += 1
    return fences


FENCES = ruby_fences()


class BrowserDocumentationContractTest(unittest.TestCase):
    def test_browser_fence_64_uses_rails_failure_screenshot_integration(self):
        code = FENCES[63]
        self.assertIn("Capybara.save_path", code)
        self.assertNotIn("config.after(:each, type: :system)", code)
        self.assertIn("FileUtils.mkdir_p", code)

    def test_upload_example_points_to_suite_scoped_disk_cleanup(self):
        section = TEXT.split("### 34.6 File uploads and downloads", 1)[1].split("### 34.7", 1)[0]
        self.assertIn("suite-level", section.lower())
        self.assertIn("Disk", section)
        self.assertIn("parallel", section.lower())

    def test_named_sessions_are_described_as_independent_not_simultaneous(self):
        section = TEXT.split("### 34.5 Browser sessions", 1)[1].split("### 34.6", 1)[0]
        self.assertIn("independent browser identities", section.lower())
        self.assertIn("does not run the users concurrently", section.lower())
        self.assertIn("committed", section.lower())

    def test_checkout_authentication_helper_is_declared_host_owned(self):
        code = FENCES[57]
        self.assertIn("sign_in helper", code)
        self.assertIn("host-app contracts", code)

    def test_driver_example_mentions_system_spec_compatibility_boundary(self):
        section = TEXT.split("### 34.2 Driver selection", 1)[1].split("### 34.3", 1)[0]
        self.assertIn("RSpec Rails", section)
        self.assertIn("Capybara", section)
        self.assertIn("js: true", section)


if __name__ == "__main__":
    unittest.main(verbosity=2)
