# frozen_string_literal: true

require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe "RoutingCampaignPreflightSystem" do
  ROOT_a2237c = File.expand_path("..", __dir__)

  it "preflight fails cleanly when ollama is unavailable" do
    Dir.mktmpdir("routing-preflight") do |dir|
      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_a2237c, "bin", "routing-campaign-preflight"),
        "--model", "missing-test-model",
        "--url", "http://127.0.0.1:1",
        "--output", File.join(dir, "preflight.json"),
        chdir: ROOT_a2237c
      )

      expect(status).not_to be_success
      expect(stderr).to include("Ollama unavailable")
    end
  end

  it "campaign runner requires preflight before evaluation" do
    runner = File.read(File.join(ROOT_a2237c, "bin", "routing-campaign"), encoding: "UTF-8")
    preflight_index = runner.index("preflight_args = [")
    evaluator_index = runner.index("evaluator_args = [")

    expect(preflight_index).not_to be_nil
    expect(evaluator_index).not_to be_nil
    expect(preflight_index).to be < evaluator_index
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_a2237c, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/routing_campaign_preflight_system_test.rb")
  end
end
