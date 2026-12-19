# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe "RoutingEvidenceVerifierSystem" do
  it "verifier rejects non json input" do
    verifier = File.join(ROOT_DIR, "bin", "routing-evidence-verify")
    _stdout, stderr, status = Open3.capture3(RbConfig.ruby, verifier,
                                             File.join(ROOT_DIR, "docs", "ROUTING_EVIDENCE_SCHEMA.md"), chdir: ROOT_DIR)

    expect(status).not_to be_success
    expect(stderr).not_to be_empty
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/routing_evidence_verifier_system_test.rb")
  end
end
