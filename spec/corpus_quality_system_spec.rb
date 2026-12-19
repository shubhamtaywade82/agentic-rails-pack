# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"

RSpec.describe "CorpusQualitySystem" do
  ROOT_13ed91 = File.expand_path("..", __dir__)
  AUDIT = File.join(ROOT_13ed91, "scripts", "audit_corpus_quality.rb")

  KNOWN_UNBENCHMARKED = {}.freeze

  def run_audit
    Open3.capture3(RbConfig.ruby, AUDIT, chdir: ROOT_13ed91)
  end

  it "corpus quality audit passes and reports exact measurements" do
    stdout, stderr, status = run_audit

    expect(status).to be_success, "#{stdout}\n#{stderr}"

    %w[
      Corpus quality audit passed.
      Skills:
      Patterns:
      Evaluations:
      Benchmark coverage:
      Routing:
    ].each { |marker| expect(stdout).to include(marker) }
    expect(stdout).to match(%r{skills: \d+/\d+ with reference examples})
    expect(stdout).to match(%r{patterns: \d+/\d+ with implementation anchors})
    expect(stdout).to match(%r{evaluations: \d+/\d+ with non-empty cases})
    expect(stdout).to match(/unbenchmarked: #{KNOWN_UNBENCHMARKED.size} files /)
  end

  it "unbenchmarked evaluations are exactly the known exceptions" do
    stdout, = run_audit

    listed = stdout[/^  unbenchmarked ids: (.*)$/, 1].to_s.split(", ")

    expect(listed.sort).to eq(KNOWN_UNBENCHMARKED.keys.sort)
  end

  it "audit classifies non empirical public evaluations explicitly" do
    paths = Dir[File.join(ROOT_13ed91, "evals", "rails-react-integration", "*.yml")] +
            Dir[File.join(ROOT_13ed91, "evals", "stack-minimality", "*.yml")]

    expect(paths).not_to be_empty

    paths.each do |path|
      text = File.read(path, encoding: "UTF-8")

      expect(text).to match(/^coverage: static-only$/)
    end
  end

  it "release archive system test uses manifest derived skill count" do
    test = File.read(File.join(ROOT_13ed91, "test", "release_archive_system_test.rb"),
                     encoding: "UTF-8")

    expect(test).not_to include('assert_equal 91, release.fetch("skills")')
    expect(test).to include("skill-manifest.yml")
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_13ed91, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/corpus_quality_system_test.rb")
  end
end
