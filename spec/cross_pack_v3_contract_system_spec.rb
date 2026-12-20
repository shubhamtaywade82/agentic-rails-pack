# frozen_string_literal: true

require "yaml"

# Contract tests for the v3 cross-pack manifest, the Rails-Node seam, and the
# wiring of the cross-pack verifier. Companion snapshots live in data/cross-pack/.
module CrossPackV3Support
  MANIFEST_PATH = File.join(ROOT_DIR, "skill-manifest.yml")
  SNAPSHOT_DIR = File.join(ROOT_DIR, "data", "cross-pack")
  SNAPSHOT_PATHS = {
    "node-agent-skills" => File.join(SNAPSHOT_DIR, "node-agent-skills.snapshot.yml"),
    "react-agent-skills" => File.join(SNAPSHOT_DIR, "react-agent-skills.snapshot.yml"),
  }.freeze
  RESOLUTIONS = %w[this_pack_wins companion_wins context_dependent split_by_language].freeze

  private

  def load_manifest
    YAML.safe_load(
      File.read(MANIFEST_PATH, encoding: "UTF-8"), permitted_classes: [], aliases: false
    )
  end

  def cross_pack
    manifest.fetch("cross_pack")
  end

  def companions
    cross_pack.fetch("companions")
  end

  def name_collisions
    Array(cross_pack.fetch("name_collisions"))
  end

  def seam_contracts
    cross_pack.fetch("seam_contracts")
  end

  def rails_node_seam
    seam_contracts.find { |entry| entry.fetch("boundary") == "rails-to-node-backend" }
  end
end

RSpec.describe("CrossPackV3ContractSystem") do
  include CrossPackV3Support

  let(:manifest) { load_manifest }

  describe "CrossPackV3ManifestContractTest" do
    it "manifest declares v3 schema" do
      expect(manifest.fetch("schema_version")).to(eq(3))
      expect(manifest.fetch("version")).to(eq(2))
    end

    it "manifest pack envelope names the pack" do
      pack = manifest.fetch("pack")

      expect(pack.fetch("name")).to(eq("agentic-rails-pack"))
      expect(pack.fetch("language")).to(eq("ruby"))
      expect(pack.fetch("runtime").to_s).not_to(be_empty)
    end

    it "cross pack declares both companions" do
      names = companions.map { |entry| entry.fetch("pack") }

      expect(names).to(include("node-agent-skills"))
      expect(names).to(include("react-agent-skills"))
    end

    it "each companion is pinned to a repo ref and snapshot" do
      companions.each { |entry| assert_companion_pinned(entry) }
    end

    it "name collision registry matches computed intersections" do
      local_skills = manifest.fetch("skills").keys

      CrossPackV3Support::SNAPSHOT_PATHS.each do |pack, path|
        assert_registry_matches_intersection(pack, path, local_skills)
      end
    end

    it "name collision resolutions are known values" do
      resolutions = name_collisions.map { |entry| entry.fetch("resolution") }

      expect(resolutions - CrossPackV3Support::RESOLUTIONS)
        .to(be_empty, "unknown name-collision resolution")
    end

    private

    def assert_companion_pinned(entry)
      expect(entry.fetch("repo")).to(match(%r{\Ahttps://github\.com/}))
      assert_companion_fields(entry)
      assert_companion_snapshot(entry)
    end

    def assert_companion_fields(entry)
      expect(entry.fetch("pinned_ref").to_s).not_to(be_empty)
      expect(entry.fetch("language").to_s).not_to(be_empty)
    end

    def assert_companion_snapshot(entry)
      snapshot = File.join(ROOT_DIR, entry.fetch("snapshot"))

      expect(File.file?(snapshot))
        .to(be(true), "missing companion snapshot #{entry.fetch('snapshot')}")
    end

    def assert_registry_matches_intersection(pack, path, local_skills)
      snapshot = YAML.safe_load(
        File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false
      )
      computed = (local_skills & Array(snapshot.fetch("skills"))).sort
      registered = name_collisions
                   .select { |entry| entry.fetch("companion_pack") == pack }
                   .map { |entry| entry.fetch("skill_name") }
                   .sort

      expect(registered)
        .to(eq(computed), "registry and computed intersection drift for #{pack}")
    end
  end

  describe "CrossPackV3SeamAndWiringTest" do
    it "rails node seam is declared with primary skill" do
      node_seam = rails_node_seam

      expect(node_seam).not_to(be_nil)
      expect(node_seam.fetch("primary_in_this_pack")).to(eq("rails-node-integration"))
    end

    it "rails node seam points at the node companion" do
      node_seam = rails_node_seam

      expect(node_seam).not_to(be_nil)
      expect(node_seam.fetch("companion_pack")).to(eq("node-agent-skills"))
      expect(node_seam.fetch("companion_side"))
        .to(eq("node-agent-skills/skills/node-ruby-integration"))
    end

    it "every seam primary skill exists on disk and in manifest" do
      seam_contracts.each do |entry|
        assert_seam_primary_present(entry.fetch("primary_in_this_pack"))
      end
    end

    it "rails node routing contract is documented" do
      routing = File.read(File.join(ROOT_DIR, "router", "ROUTING.md"), encoding: "UTF-8")

      expect(routing).to(include("## Rails and Node cross-stack routing"))
      expect(routing).to(include("node-agent-skills/skills/node-ruby-integration"))
      expect(routing).to(include("rails-node-integration"))
    end

    it "cross pack verifier is present and executable" do
      verifier = File.join(ROOT_DIR, "bin", "cross-pack-verify")

      expect(File.file?(verifier)).to(be(true))
      expect(File.executable?(verifier))
        .to(be(true), "bin/cross-pack-verify must be executable")
    end

    it "validator invokes this system test" do
      validate = File.read(File.join(ROOT_DIR, "bin", "validate"))

      expect(validate).to(include("test/cross_pack_v3_contract_system_test.rb"))
    end

    private

    def assert_seam_primary_present(primary)
      skill_file = File.join(ROOT_DIR, "skills", primary, "SKILL.md")

      expect(File.file?(skill_file)).to(be(true), "seam primary #{primary} has no SKILL.md")
      expect(manifest.fetch("skills").key?(primary))
        .to(be(true), "seam primary #{primary} missing from manifest skills")
    end
  end
end
