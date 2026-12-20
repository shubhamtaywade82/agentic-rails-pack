# frozen_string_literal: true

require "tmpdir"
require "fileutils"
require_relative "../scripts/kit_stack_pack_conformance"

# Failure-mode coverage for the kit stack pack conformance mirror. The kit's zod schema is the
# authority; these tests pin the refusals this repository promises locally, so a drift in pack.yml
# fails bin/validate before it reaches the kit.
RSpec.describe("KitStackPackConformanceSystem") do
  describe "KitStackPackConformanceSystemTest" do
    let(:pack_dir_name) { KitStackPackConformance::PACK_DIR_NAME }

    def valid_pack
      identity_fixture.merge(
        "detection" => [{ "stack" => "agentic-rails",
                          "requires" => { "exists" => "config/application.rb" } }],
        "tools" => [{ "id" => "rspec", "requires" => { "exists" => ".rspec" } }],
        "commands" => commands_fixture,
        "codeIntelligence" => code_intelligence_fixture,
      )
    end

    def identity_fixture
      {
        "schemaVersion" => 1,
        "id" => pack_dir_name,
        "name" => "Agentic Rails Pack",
        "description" => "test",
        "version" => "0.1.0",
        "stacks" => ["agentic-rails"],
        "kitCompatibility" => ">=1.32.1",
        "supersedes" => ["ruby-rails"],
      }
    end

    def commands_fixture
      {
        "test" => [{ "when" => "rspec", "argv" => %w[bundle exec rspec] },
                   { "argv" => ["bin/rails", "test"] }],
        "lint" => [],
      }
    end

    def code_intelligence_fixture
      {
        "provider" => "rails-flow-explorer",
        "serverId" => "rails-flow-explorer",
        "health" => { "tool" => "rfe_health", "schemaVersion" => "1.0", "okStatus" => "reachable",
                      "label" => "rails-ai-context" },
      }
    end

    def errors(pack, dir: pack_dir_name)
      KitStackPackConformance.errors_for(pack, dir_name: dir)
    end

    it "shipped pack conforms to the kit shape" do
      expect(KitStackPackConformance.run(ROOT_DIR)).to(eq([]))
    end

    it "valid base pack has no errors" do
      expect(errors(valid_pack)).to(eq([]))
    end

    it "id must equal the directory name" do
      expect(errors(valid_pack, dir: "other-name").join).to(include("must equal the directory name"))
    end

    it "unknown top level key is refused because the kit schema is strict" do
      pack = valid_pack.merge("api_version" => 1)

      expect(errors(pack).join).to(include('unknown key "api_version" in top level'))
    end

    it "detection stack must be declared in stacks" do
      pack = valid_pack.merge("detection" => [{ "stack" => "undeclared",
                                                "requires" => { "exists" => "x" } }])

      expect(errors(pack).join).to(include("is not declared in stacks"))
    end

    it "when must name a declared tool" do
      pack = valid_pack
      pack["commands"]["test"] = [{ "when" => "minitest", "argv" => ["bin/rails", "test"] }]

      expect(errors(pack).join).to(include("names no declared tool"))
    end

    it "supersedes may not name the packs own stack" do
      pack = valid_pack.merge("supersedes" => ["agentic-rails"])

      expect(errors(pack).join).to(include("names one of this pack's own stacks"))
    end

    it "argv must be an array of strings not a shell string" do
      pack = valid_pack
      pack["commands"]["test"] = [{ "argv" => "bin/rails test" }]

      expect(errors(pack).join).to(include("argv must be a non-empty array"))
    end

    it "argv entries must be non empty strings" do
      pack = valid_pack
      pack["commands"]["test"] = [{ "argv" => ["bin/rails", ""] }]

      expect(errors(pack).join).to(include("argv must contain only non-empty strings"))
    end

    it "unknown command step is refused" do
      pack = valid_pack
      pack["commands"]["deploy"] = [{ "argv" => %w[cap production deploy] }]

      expect(errors(pack).join).to(include('unknown key "deploy" in commands'))
    end

    it "code intelligence keys are closed" do
      pack = valid_pack
      pack["codeIntelligence"]["token"] = "secret"

      expect(errors(pack).join).to(include('unknown key "token" in codeIntelligence'))
    end

    it "version must be semver" do
      expect(errors(valid_pack.merge("version" => "one")).join).to(include("must be semver"))
    end

    it "scanner policy is not a pack field" do
      pack = valid_pack.merge("review" => { "scanners" => [] })

      expect(errors(pack).join).to(include('unknown key "review"'))
    end
  end

  # File-level refusals: the retired manifest, a missing pack.yml, and YAML the kit would not parse
  # as plain data.
  describe "KitStackPackRunSystemTest" do
    it "retired manifest yml is refused when present" do
      Dir.mktmpdir do |root|
        FileUtils.mkdir_p(File.join(root, "stack-pack"))
        File.write(File.join(root, "stack-pack", "manifest.yml"), "api_version: 1\n")

        expect(KitStackPackConformance.run(root).join).to(include("retired stack-pack/manifest.yml is present"))
      end
    end

    it "missing pack yml is reported not skipped" do
      Dir.mktmpdir do |root|
        expect(KitStackPackConformance.run(root).join).to(include("missing"))
      end
    end

    it "yaml aliases are refused because the kit parses plain data" do
      Dir.mktmpdir do |root|
        dir = File.join(root, "stack-pack", KitStackPackConformance::PACK_DIR_NAME)
        FileUtils.mkdir_p(dir)
        File.write(File.join(dir, "pack.yml"), "base: &b {x: 1}\nother: *b\n")

        expect(KitStackPackConformance.run(root).join).to(include("does not parse"))
      end
    end
  end
end
