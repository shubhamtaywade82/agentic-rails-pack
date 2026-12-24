# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe("RoutingEvalTimeoutSystem") do
  subject(:result) do
    Dir.mktmpdir("routing-eval-timeout") do |dir|
      output = File.join(dir, "campaign.json")
      _stdout, stderr, = Open3.capture3(RbConfig.ruby, File.join(ROOT_DIR, "bin", "routing-eval"),
                                        "--command", "sleep 30", "--case", case_id, "--runs", "1",
                                        "--timeout", "1", "--output", output, chdir: ROOT_DIR)
      campaign = File.file?(output) ? JSON.parse(File.read(output, encoding: "UTF-8")) : nil
      { stderr:, campaign: }
    end
  end

  let(:case_id) { "password-recovery-not-authorization" }
  let(:run) { result.fetch(:campaign).fetch("cases").fetch(case_id).fetch("runs").first }

  it "does not crash when a timed-out agent has no exit status" do
    expect(result.fetch(:stderr)).not_to(include("NoMethodError"))
  end

  it "records the timed-out run as invalid" do
    expect(run.fetch("status")).to(eq("invalid"))
  end

  it "explains that the agent did not exit successfully" do
    expect(run.fetch("validation_errors")).to(include("agent process did not exit successfully"))
  end

  it "marks the agent execution as timed out" do
    expect(run.fetch("agent").fetch("timed_out")).to(be(true))
  end
end
