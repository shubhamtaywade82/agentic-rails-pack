# Unicode Scanner Template

Adapt this Ruby script for the consuming project's CI and pre-commit hooks.
Exit 0 = clean, Exit 2 = policy violation.

```ruby
#!/usr/bin/env ruby
# frozen_string_literal: true

DANGEROUS_CODEPOINTS = /[\u200B-\u200F\u202A-\u202E\u2060-\u206F\uFEFF\u{E0000}-\u{E007F}\uFE00-\uFE0F]/u

TARGETS = ARGV.empty? ? Dir.glob(
  "{AGENTS.md,CLAUDE.md,GEMINI.md,.agents/**/*,.claude/**/*,.codex/**/*,.cursor/**/*,.opencode/**/*,.mcp.json,opencode.json,docs/adr/**/*}",
  File::FNM_DOTMATCH
).select { |f| File.file?(f) } : ARGV.select { |f| File.file?(f) }

violations = []

TARGETS.each do |path|
  content = File.read(path, encoding: "UTF-8")
  content.each_line.with_index(1) do |line, lineno|
    next unless line.match?(DANGEROUS_CODEPOINTS)

    codes = line.scan(DANGEROUS_CODEPOINTS).uniq.map { |c| format("U+%04X", c.ord) }
    violations << "#{path}:#{lineno} contains hidden/bidi/tag Unicode: #{codes.join(', ')}"
  end
rescue ArgumentError
  # Skip non-UTF8 binary assets
end

if violations.any?
  warn "BLOCKED [rules-poisoning]: Hidden Unicode detected in agent/policy files:"
  violations.each { |v| warn "  - #{v}" }
  exit 2
end
```

## Adaptation notes

- Add the scanner to pre-commit hooks and CI so every PR is checked.
- The codepoint ranges are examples, not an exhaustive list; update them
  when new attack techniques are disclosed.
- Target the specific agent-config paths your project uses rather than
  scanning everything (keep the scan fast for the edit loop).
