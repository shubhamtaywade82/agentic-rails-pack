# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe("SkillPackVerificationSystem") do
  it "verifier requires an installation root" do
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT_DIR, "bin", "skill-pack-verify"),
      chdir: ROOT_DIR,
    )

    expect(status).not_to(be_success)
    expect(stdout).to(be_empty)
    expect(stderr).to(include("--root is required"))
  end

  it "installer documents verification command" do
    source = File.read(File.join(ROOT_DIR, "bin", "install"), encoding: "UTF-8")
    verifier = File.read(File.join(ROOT_DIR, "bin", "skill-pack-verify"), encoding: "UTF-8")

    expect(source).to(include("INSTALLATION.json"))
    expect(verifier).to(include("skill_manifest_sha256"))
    expect(verifier).to(include("routing_contract_sha256"))
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/skill_pack_verification_system_test.rb"))
  end
end
