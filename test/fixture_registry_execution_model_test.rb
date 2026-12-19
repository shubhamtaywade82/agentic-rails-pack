# frozen_string_literal: true

require "fileutils"
require "minitest/autorun"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/fixture_registry"

# The execution model decides whether a fixture runs under plain Ruby or under
# its own Bundler environment. The registry-wide default must apply only when an
# entry does not declare one, and both the runner and the audit depend on that.
class FixtureRegistryExecutionModelTest < Minitest::Test
  def with_registry(yaml)
    Dir.mktmpdir("fixture-registry-model") do |root|
      FileUtils.mkdir_p(File.join(root, "benchmarks", "demo"))
      File.write(File.join(root, "benchmarks", "demo", "fixtures.yml"), yaml)
      yield(RubyAgentSkills::FixtureRegistry.new(
        root:, evaluation_set: "demo", fixture_root: "benchmarks/demo/fixtures",
      ))
    end
  end

  INHERITANCE_YAML = <<~YAML
    execution_model: plain_ruby_model
    fixtures:
      inherited:
        root: benchmarks/demo/fixtures/inherited
      booted:
        root: benchmarks/demo/fixtures/booted
        execution_model: rails_application
  YAML

  def test_entries_inherit_the_registry_default_unless_they_declare_their_own
    with_registry(INHERITANCE_YAML) do |registry|
      assert_equal("plain_ruby_model", registry.execution_model("inherited"))
      assert_equal("rails_application", registry.execution_model("booted"))
    end
  end

  def test_registry_without_a_default_is_plain_ruby
    with_registry(<<~YAML) do |registry|
      fixtures:
        bare:
          root: benchmarks/demo/fixtures/bare
    YAML
      assert_equal("plain_ruby_model", registry.execution_model("bare"))
    end
  end

  def test_support_paths_default_to_none_and_are_listed_when_declared
    with_registry(<<~YAML) do |registry|
      fixtures:
        plain:
          root: benchmarks/demo/fixtures/plain
        booted:
          root: benchmarks/demo/fixtures/booted
          support_paths: [Gemfile, Gemfile.lock, config]
    YAML
      assert_empty(registry.support_paths("plain"))
      assert_equal(%w[Gemfile Gemfile.lock config], registry.support_paths("booted"))
    end
  end

  def test_undeclared_entry_is_refused
    with_registry("fixtures: {}\n") do |registry|
      assert_raises(RubyAgentSkills::FixtureRegistry::Error) { registry.execution_model("absent") }
    end
  end
end
