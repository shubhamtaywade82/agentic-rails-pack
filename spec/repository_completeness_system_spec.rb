# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe "RepositoryCompletenessSystem" do
  ROOT = File.expand_path("..", __dir__)

  it "completeness audit passes" do
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT, "scripts", "audit_repository_completeness.rb"),
      chdir: ROOT
    )

    expect(status).to be_success, "#{stdout}\n#{stderr}"
    expect(stdout).to include("Completeness audit passed.")
  end

  it "validator invokes every system test" do
    validator = File.read(File.join(ROOT, "bin", "validate"), encoding: "UTF-8")
    Dir[File.join(ROOT, "test", "*_system_test.rb")].each do |path|
      relative = path.delete_prefix("#{ROOT}/")

      expect(validator).to include(relative), "bin/validate must invoke #{relative}"
    end
  end

  it "iteration 46 framework delta is documented" do
    iterations = File.read(File.join(ROOT, "docs", "ITERATIONS.md"), encoding: "UTF-8")
    audit = File.read(File.join(ROOT, "docs", "REPOSITORY_COMPLETENESS_AUDIT.md"),
                      encoding: "UTF-8")

    expect(iterations).to include("## Iteration 46 — Repository-wide Completeness and Gap Audit")
    expect(iterations).to include("## Iteration 47 — Evaluation and Benchmark Hardening")
    expect(iterations).to include("## Iteration 48 — Final Release and Public-Readiness Hardening")
    %w[
      ActiveJob::Continuable
      Rails.event
      Markdown rendering
      deprecated associations
      config/ci.rb
      Solid Cache
      Solid Cable
      Kamal
      rails credentials:fetch
    ].each { |term| expect(audit).to include(term) }
  end
end
