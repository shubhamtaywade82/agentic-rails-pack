# frozen_string_literal: true

RSpec.describe("ValidationGateIntegritySystem") do
  let(:validate_path) { File.join(ROOT_DIR, "bin", "validate") }
  let(:intentional_repeats) { {} }

  def validate_script
    File.read(validate_path, encoding: "UTF-8")
  end

  it "validation gate bootstraps root before use" do
    script = validate_script
    expected = <<~BASH
      #!/usr/bin/env bash
      set -euo pipefail

      ROOT="$(cd "$(dirname "$0")/.." && pwd)"
    BASH

    expect(script).to(start_with(expected))
  end

  it "validation gate uses repository root for all ruby paths" do
    commands = validate_script.lines.select do |line|
      line.start_with?("ruby ") || line.include?("bundle exec rspec")
    end
    unrooted = commands.reject { |line| line.include?("$ROOT") }

    expect(unrooted).to(be_empty)
  end

  it "validation gate invokes the framework drift check and RSpec suite" do
    script = validate_script

    expect(script).to(include('ruby "$ROOT/scripts/audit_framework_drift.rb"'))
    expect(script).to(include('(cd "$ROOT" && bundle exec rspec)'))
  end

  it "validation gate has no unexplained duplicate commands" do
    commands = validate_script.lines.map(&:strip).select do |line|
      line.start_with?("ruby ") || line.include?("bundle exec rspec")
    end
    repeated = commands.tally.select { |_command, count| count > 1 }.keys

    expect(repeated - intentional_repeats.keys).to(be_empty)
  end
end
