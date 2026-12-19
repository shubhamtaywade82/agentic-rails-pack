# frozen_string_literal: true

require "yaml"

RSpec.describe "CrossPackContractSystem" do
  ROOT_53868b = File.expand_path("..", __dir__)
  SNAPSHOT_PATH = File.join(ROOT_53868b, "data", "cross-pack", "react-agent-skills.snapshot.yml")
  MANIFEST_PATH = File.join(ROOT_53868b, "skill-manifest.yml")

  before do
    @snapshot = YAML.safe_load(
      File.read(SNAPSHOT_PATH, encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false
    )
    @manifest = YAML.safe_load(
      File.read(MANIFEST_PATH, encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false
    )
  end

  it "snapshot metadata is well formed" do
    expect(@snapshot.fetch("companion_repository")).to eq("shubhamtaywade82/react-agent-skills")
    expect(@snapshot.fetch("companion_commit")).to match(/\A[0-9a-f]{40}\z/)
    expect(@snapshot.fetch("captured_at").to_s).to match(/\A\d{4}-\d{2}-\d{2}\z/)
  end

  it "snapshot skill names are unique and kebab case" do
    skills = Array(@snapshot.fetch("skills"))
    malformed = skills.grep_v(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)

    expect(skills).not_to be_empty
    expect(malformed).to be_empty
    expect(skills).to eq(skills.uniq)
  end

  it "documented name collisions match the companion snapshot" do
    local_skills = @manifest.fetch("skills").keys
    companion_skills = Array(@snapshot.fetch("skills"))
    computed = (local_skills & companion_skills).sort
    documented = Array(@snapshot.fetch("documented_name_collisions")).sort

    expect(computed).to eq(documented)
  end

  it "validator invokes this system test" do
    validate = File.read(File.join(ROOT_53868b, "bin", "validate"))

    expect(validate).to include("test/cross_pack_contract_system_test.rb")
  end
end
