# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe "RoutingEvidenceVerifierSystem" do
  ROOT_09b644 = File.expand_path("..", __dir__)

  it "verifier rejects non json input" do
    verifier = File.join(ROOT_09b644, "bin", "routing-evidence-verify")
    _stdout, stderr, status = Open3.capture3(RbConfig.ruby, verifier,
                                             File.join(ROOT_09b644, "docs", "ROUTING_EVIDENCE_SCHEMA.md"), chdir: ROOT_09b644)

    expect(status).not_to be_success
    expect(stderr).not_to be_empty
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_09b644, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/routing_evidence_verifier_system_test.rb")
  end
end
