# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"

RSpec.describe("CorpusQualitySystem") do
  let(:audit) { File.join(ROOT_DIR, "scripts", "audit_corpus_quality.rb") }

  let(:known_unbenchmarked) { { "minitest-lifecycle-contract" => true } }

  def run_audit
    Open3.capture3(RbConfig.ruby, audit, chdir: ROOT_DIR)
  end

  it "corpus quality audit passes and reports exact measurements" do
    stdout, stderr, status = run_audit

    expect(status).to(be_success, "#{stdout}\n#{stderr}")

    %w[
      Corpus quality audit passed.
      Skills:
      Patterns:
      Evaluations:
      Benchmark coverage:
      Routing:
    ].each { |marker| expect(stdout).to(include(marker)) }
    expect(stdout).to(match(%r{skills: \d+/\d+ with reference examples}))
    expect(stdout).to(match(%r{patterns: \d+/\d+ with implementation anchors}))
    expect(stdout).to(match(%r{evaluations: \d+/\d+ with non-empty cases}))
    expect(stdout).to(match(/unbenchmarked: #{known_unbenchmarked.size} files /))
  end

  it "unbenchmarked evaluations are exactly the known exceptions" do
    stdout, = run_audit

    listed = stdout[/^  unbenchmarked ids: (.*)$/, 1].to_s.split(", ")

    expect(listed.sort).to(eq(known_unbenchmarked.keys.sort))
  end

  it "audit classifies non empirical public evaluations explicitly" do
    paths = Dir[File.join(ROOT_DIR, "evals", "rails-react-integration", "*.yml")] +
            Dir[File.join(ROOT_DIR, "evals", "stack-minimality", "*.yml")]

    expect(paths).not_to(be_empty)

    paths.each do |path|
      text = File.read(path, encoding: "UTF-8")

      expect(text).to(match(/^coverage: static-only$/))
    end
  end

  it "release archive system test uses manifest derived skill count" do
    spec = File.read(File.join(ROOT_DIR, "spec", "release_archive_system_spec.rb"),
                     encoding: "UTF-8")

    expect(spec).not_to(include('eq(91), release.fetch("skills")'))
    expect(spec).to(include("skill-manifest.yml"))
    expect(spec).to(include("expected_skill_count"))
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("bundle exec rspec"))
  end
end
