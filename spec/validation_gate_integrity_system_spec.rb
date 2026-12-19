# frozen_string_literal: true

RSpec.describe "ValidationGateIntegritySystem" do
  ROOT = File.expand_path("..", __dir__)
  VALIDATE_PATH = File.join(ROOT, "bin", "validate")
  INTENTIONAL_REPEATS = {}.freeze

  def validate_script
    File.read(VALIDATE_PATH, encoding: "UTF-8")
  end

  it "validation gate bootstraps root before use" do
    script = validate_script
    expected = <<~BASH
      #!/usr/bin/env bash
      set -euo pipefail

      ROOT="$(cd "$(dirname "$0")/.." && pwd)"
    BASH

    expect(script).to start_with(expected)
  end

  it "validation gate uses repository root for all ruby paths" do
    ruby_lines = validate_script.lines.select { |line| line.start_with?("ruby ") }
    unrooted = ruby_lines.reject { |line| line.include?("$ROOT/") }

    expect(unrooted).to be_empty
  end

  it "validation gate invokes the framework drift check and test" do
    script = validate_script

    expect(script).to include('ruby "$ROOT/scripts/audit_framework_drift.rb"')
    expect(script).to include('ruby -I"$ROOT/test" "$ROOT/test/framework_drift_system_test.rb"')
  end

  it "validation gate has no unexplained duplicate commands" do
    commands = validate_script.lines.map(&:strip).select { |line| line.start_with?("ruby ") }
    repeated = commands.tally.select { |_command, count| count > 1 }.keys

    expect(repeated - INTENTIONAL_REPEATS.keys).to be_empty
  end
end
