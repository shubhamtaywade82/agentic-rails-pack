# frozen_string_literal: true

require "json"
require "fileutils"
require "open3"
require "tmpdir"

module CodeReviewToolFixtures
  FINDING = {
    "id" => "F-001",
    "severity" => "P1",
    "classification" => "authorization",
    "file" => "app/controllers/orders_controller.rb",
    "line" => 18,
    "title" => "Order lookup is not tenant-scoped",
    "scenario" => "A user supplies another tenant's order ID.",
    "impact" => "Another tenant's order may be disclosed.",
    "violated_contract" => "Users access only orders owned by their tenant.",
    "evidence" => "Order.find(params[:id]) has no later policy check.",
    "action" => "Scope the lookup and add a cross-tenant request test.",
    "status" => "confirmed",
  }.freeze
  METADATA = {
    "scope" => "PR #123",
    "standards_assessment" => "One confirmed standards violation.",
    "specification_assessment" => "Acceptance criteria are met.",
    "remaining_uncertainty" => ["Production database was unavailable."],
    "commands_executed" => [{ "command" => "bundle exec rails test", "output" => "passed" }],
  }.freeze
end

RSpec.describe("AiCodeReviewToolsSystem") do
  let(:scripts) { File.join(ROOT_DIR, "skills", "ai-code-review", "scripts") }
  let(:finding) { CodeReviewToolFixtures::FINDING }
  let(:python) { ENV.fetch("PYTHON", "python3") }
  let(:tmpdir) { Dir.mktmpdir("ai-review") }

  before do
    _out, _err, status = Open3.capture3(python, "--version")
    skip("python3 is required for report tool tests") unless status.success?
  end

  after do
    FileUtils.remove_entry(tmpdir) if tmpdir && File.directory?(tmpdir)
  end

  def write_json(name, value)
    path = File.join(tmpdir, name)
    File.write(path, JSON.pretty_generate(value))
    path
  end

  def invoke(tool, *args)
    command = [python, File.join(scripts, tool), *args]
    Open3.capture3(*command, chdir: ROOT_DIR)
  end

  def format_report(findings, metadata = CodeReviewToolFixtures::METADATA)
    input = write_json("findings.json", findings)
    meta = write_json("metadata.json", metadata)
    output = File.join(tmpdir, "report")
    stdout, stderr, status = invoke(
      "format_findings.py", input, "--output-dir", output, "--metadata", meta
    )
    raise(StandardError, "#{stdout}\n#{stderr}") unless status.success?

    output
  end

  it "formatter writes findings and review evidence" do
    output = format_report([finding])
    data = JSON.parse(File.read(File.join(output, "findings.json")))
    report = File.read(File.join(output, "report.md"))
    actual = [
      data.fetch("findings").first.fetch("id"),
      report.include?("Standards assessment"),
      report.include?("Specification assessment"),
      report.include?("Production database was unavailable."),
      report.include?("Order lookup is not tenant-scoped"),
    ]

    expect(actual).to(eq(["F-001", true, true, true, true]))
  end

  it "formatter rejects duplicate ids and invalid values" do
    invalid = finding.merge("severity" => "P4", "status" => "unknown")
    input = write_json("findings.json", [finding, invalid])
    _out, err, status = invoke(
      "format_findings.py", input, "--output-dir", File.join(tmpdir, "out")
    )
    actual = [
      status.success?, err.include?("invalid severity"),
      err.include?("invalid status"), err.include?("duplicate id")
    ]

    expect(actual).to(eq([false, true, true, true]))
  end

  it "audit rejects systemic claim with fewer than three instances" do
    item = finding.merge("zone" => "authorization", "systemic" => true, "instances" => %w[a b])
    input = write_json("audit.json", [item])
    _out, err, status = invoke(
      "audit_findings.py", input, "--output-dir", File.join(tmpdir, "out")
    )

    expect([status.success?, err.include?("at least three concrete instances")])
      .to(eq([false, true]))
  end

  def audit_report(item, zones)
    input = write_json("audit.json", [item])
    meta = write_json("metadata.json", { "zones_audited" => zones })
    output = File.join(tmpdir, "audit")
    stdout, stderr, status = invoke(
      "audit_findings.py", input, "--output-dir", output, "--metadata", meta
    )
    raise(StandardError, "#{stdout}\n#{stderr}") unless status.success?

    File.read(File.join(output, "report.md"))
  end

  it "audit report lists risk zones and instances" do
    item = finding.merge("zone" => "authorization", "systemic" => true, "instances" => %w[a b c])
    report = audit_report(item, %w[authorization persistence])
    actual = [
      report.include?("Risk-zone coverage"),
      report.include?("authorization"),
      report.include?("Instances"),
    ]

    expect(actual).to(eq([true, true, true]))
  end

  it "helper shell scripts have valid bash syntax" do
    results = %w[git_context.sh repo_inventory.sh run_focused_tests.sh].map do |name|
      _out, err, status = Open3.capture3("bash", "-n", File.join(scripts, name))
      [status.success?, name, err]
    end

    expect(results.map(&:first)).to(eq([true, true, true]))
  end
end
