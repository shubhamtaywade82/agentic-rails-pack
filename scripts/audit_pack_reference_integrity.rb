#!/usr/bin/env ruby
# frozen_string_literal: true

# ENF-10 (NEMESIS_PROGRAM): skills contain no deterministic tables. No
# command lists, gate tables or policy verdicts restated in prompt-layer
# knowledge; pack-owned data is referenced by name instead.
#
# The pack owns the verification argv (stack-pack/agentic-rails-pack/
# pack.yml commands + profile.json security scanners). Skills and patterns
# reference it as `agentic-rails-pack#commands.<step>`, never restate it.
#
# Scope is the prompt layer: skills/**/*.md and patterns/**/*.md.
# Executable scripts under skills/**/scripts are tooling behaviour, not
# restated documentation (run_focused_tests.sh detects the runner at
# runtime exactly the way the pack's `when:` conditions do), so they are
# out of scope.

require "optparse"

default_root = File.expand_path("..", __dir__)
options = { root: default_root }

OptionParser.new do |opts|
  opts.banner = "usage: ruby scripts/audit_pack_reference_integrity.rb [--root PATH]"
  opts.on("--root PATH", "Repository root to audit") do |value|
    options[:root] = File.expand_path(value)
  end
end.parse!

root = options[:root]

# Pack-owned argv, as literal command text. `bin/rails test` matches only
# the bare fallback, never the test:system / test:all variants.
OWNED_ARGV = [
  /bundle exec rubocop/i,
  /bundle exec rspec/i,
  /bundle exec brakeman/i,
  /bundle exec bundle-audit/i,
  /bundle-audit check/i,
  %r{bin/rails test(?![\w:])}i
].freeze

# Generated-artifact exemptions. Each entry records why the file may carry
# literal argv without restating pack authority; the file itself must carry
# a matching `cd04-exempt` marker comment so the exemption stays visible
# where a reader lands.
EXEMPT = {
  "skills/rails-quality-gate/references/gate-script-template.md" =>
    "generated-product template for third-party repos; its argv (with gate-specific flags) " \
    "is the template's product, not pack authority. Pack-managed repos resolve argv " \
    "from agentic-rails-pack#commands.* instead."
}.freeze

def flag(path, line_number, line)
  "#{path}:#{line_number}: restates pack-owned command data: #{line.strip}"
end

errors = []
targets = Dir[File.join(root, "skills", "**",
                        "*.md")] + Dir[File.join(root, "patterns", "**", "*.md")]
targets.each do |path|
  relative = path.sub("#{root}/", "")
  next if EXEMPT.key?(relative) && File.read(path, encoding: "UTF-8").include?("cd04-exempt")

  if EXEMPT.key?(relative)
    errors << "#{relative}: exempted in the audit but missing its cd04-exempt marker comment"
  end

  File.readlines(path, encoding: "UTF-8").each_with_index do |line, index|
    OWNED_ARGV.each do |pattern|
      if line.match?(pattern)
        errors << flag(relative, index + 1, line)
        break
      end
    end
  end
end

if errors.empty?
  puts "Pack reference integrity audit passed."
else
  puts "Pack reference integrity audit"
  errors.each { |error| puts "ERROR: #{error}" }
  puts "#{errors.length} restatement(s) of pack-owned command data"
  abort "pack reference integrity audit failed"
end
