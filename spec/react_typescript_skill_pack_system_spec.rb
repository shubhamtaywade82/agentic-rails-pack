# frozen_string_literal: true

require "yaml"

RSpec.describe("ReactTypescriptSkillPackOwnership") do
  describe "ReactTypescriptSkillPack" do
    let(:skills) do
      %w[
        typescript-core-engineering
        typescript-type-design
        typescript-runtime-contracts
        react-component-engineering
        react-state-effects
        react-data-fetching
        react-testing-engineering
        react-accessibility-performance
        react-architecture
      ]
    end

    def manifest
      YAML.safe_load(
        File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      )
    end

    it "all react typescript skills are relocated and routed" do
      data = manifest
      routing = File.read(File.join(ROOT_DIR, "router", "ROUTING.md"), encoding: "UTF-8")

      skills.each do |skill|
        expect(File.exist?(File.join(ROOT_DIR, "skills", skill))).to(be(false))
        expect(data.fetch("relocated_skills").key?(skill)).to(be(true))
        expect(routing).to(include(skill))
      end
    end

    it "react typescript patterns and evals are removed" do
      expect(File.exist?(File.join(ROOT_DIR, "patterns", "react-typescript"))).to(be(false))
      expect(File.exist?(File.join(ROOT_DIR, "evals", "react-typescript"))).to(be(false))
      expect(manifest.fetch("patterns").key?("react-typescript")).to(be(false))
    end

    it "react typescript evaluations are removed" do
      entries = manifest.fetch("evaluations").select do |name, _|
        name.to_s.start_with?("react-typescript-", "react-")
      end

      expect(entries).to(be_empty)
    end

    it "validator executes this system test" do
      validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

      expect(validator).to(include("test/react_typescript_skill_pack_system_test.rb"))
    end
  end

  describe "RailsReactIntegrationOwnershipSystem" do
    let(:patterns) do
      %w[
        rails-react-integration-mode rails-react-typed-api-contract
        rails-react-validation-error-mapping rails-react-csrf-session-fetch
        rails-react-pagination-contract
      ]
    end

    def manifest
      YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    end

    it "integration skill and evaluation are outside the react typescript family" do
      data = manifest

      expect(data.dig("skills", "rails-react-integration", "family")).to(eq("rails"))
      eval_paths = data.dig("evaluations", "rails-react-integration", "paths")
      expect(eval_paths)
        .to(eq(["evals/rails-react-integration/rails-react-integration-contract.yml"]))
    end

    it "integration patterns are registered in the rails family" do
      rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

      patterns.each do |name|
        path = "patterns/rails/#{name}.md"

        expect(rails_patterns).to(include(path))
        expect(File.read(File.join(ROOT_DIR, path), encoding: "UTF-8")).to(match(/^family: rails$/))
      end
    end
  end
end
