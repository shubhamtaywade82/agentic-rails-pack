# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe "RoutingCampaignEvidenceSystem" do
  ROOT_d6ca1f = File.expand_path("..", __dir__)

  it "packager rejects invalid campaign before collecting artifacts" do
    Dir.mktmpdir("routing-campaign-evidence") do |dir|
      File.write(File.join(dir, "campaign.json"), JSON.pretty_generate({ "protocol_version" => 1 }))
      File.write(File.join(dir, "routing-report.json"), JSON.pretty_generate({ "summary" => {} }))

      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_d6ca1f, "bin", "routing-campaign-evidence"),
        dir,
        chdir: ROOT_d6ca1f
      )

      expect(status).not_to be_success
      expect(stderr).to include("campaign intake verification failed")
    end
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_d6ca1f, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/routing_campaign_evidence_system_test.rb")
  end
end
