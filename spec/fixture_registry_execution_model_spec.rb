# frozen_string_literal: true

require "tmpdir"
require_relative "../lib/ruby_agent_skills/fixture_registry"

RSpec.describe("FixtureRegistryExecutionModel") do
  def with_registry(yaml)
    Dir.mktmpdir("fixture-registry-model") do |root|
      FileUtils.mkdir_p(File.join(root, "benchmarks", "demo"))
      File.write(File.join(root, "benchmarks", "demo", "fixtures.yml"), yaml)
      yield(RubyAgentSkills::FixtureRegistry.new(
        root:, evaluation_set: "demo", fixture_root: "benchmarks/demo/fixtures",
      ))
    end
  end

  let(:inheritance_yaml) do
    <<~YAML
      execution_model: plain_ruby_model
      fixtures:
        inherited:
          root: benchmarks/demo/fixtures/inherited
        booted:
          root: benchmarks/demo/fixtures/booted
          execution_model: rails_application
    YAML
  end

  it "entries inherit the registry default unless they declare their own" do
    with_registry(inheritance_yaml) do |registry|
      expect(registry.execution_model("inherited")).to(eq("plain_ruby_model"))
      expect(registry.execution_model("booted")).to(eq("rails_application"))
    end
  end

  it "registry without a default is plain ruby" do
    with_registry(<<~YAML) do |registry|
      fixtures:
        bare:
          root: benchmarks/demo/fixtures/bare
    YAML
      expect(registry.execution_model("bare")).to(eq("plain_ruby_model"))
    end
  end

  it "support paths default to none and are listed when declared" do
    with_registry(<<~YAML) do |registry|
      fixtures:
        plain:
          root: benchmarks/demo/fixtures/plain
        booted:
          root: benchmarks/demo/fixtures/booted
          support_paths: [Gemfile, Gemfile.lock, config]
    YAML
      expect(registry.support_paths("plain")).to(be_empty)
      expect(registry.support_paths("booted")).to(eq(%w[Gemfile Gemfile.lock config]))
    end
  end

  it "undeclared entry is refused" do
    with_registry("fixtures: {}\n") do |registry|
      expect { registry.execution_model("absent") }.to(raise_error(RubyAgentSkills::FixtureRegistry::Error))
    end
  end
end
