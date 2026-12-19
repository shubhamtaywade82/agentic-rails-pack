# frozen_string_literal: true

require "minitest/autorun"
require "json"
require "fileutils"

# Validates the ProfilePack JSON artifact (stack-pack/agentic-rails-pack/profile.json)
# against the kit's CT-05 contract shape: id, stack, impactRules[], commands,
# significance, conventions. Offline — no kit import.
class ProfilePackSystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  PATH = File.join(ROOT, "stack-pack", "agentic-rails-pack", "profile.json")
  RISK_BANDS = %w[R0 R1 R2 R3 R4].freeze

  def data
    @data ||= JSON.parse(File.read(PATH))
  end

  def test_artifact_exists_and_parses
    assert_path_exists(PATH, "profile.json missing")

    assert_kind_of(Hash, data)
  end

  def test_required_top_level_keys
    %w[id stack impactRules commands significance conventions].each do |k|
      assert(data.key?(k), "missing key #{k}")
    end
  end

  def test_id_and_stack
    assert_equal("agentic-rails-pack", data["id"])
    assert_equal("agentic-rails", data["stack"])
  end

  def test_impact_rules_is_non_empty_array
    assert_kind_of(Array, data["impactRules"])
    refute_empty(data["impactRules"])
  end

  def test_impact_rules_have_pattern_and_risk
    data["impactRules"].each do |rule|
      assert(rule.key?("pattern") && rule["pattern"].is_a?(String) && !rule["pattern"].empty?)
      assert_includes(RISK_BANDS, rule["risk"], "invalid risk band #{rule['risk']}")
    end
  end

  def test_commands_shape
    cmds = data["commands"]

    assert_kind_of(Hash, cmds)
    refute_empty(cmds)
    cmds.each { |name, argv| assert_argv_entry(name, argv) }
  end

  def test_significance_shape
    sig = data["significance"]

    assert_kind_of(Hash, sig)
    assert(sig["maxRuntimeMs"].is_a?(Integer) && sig["maxRuntimeMs"].positive?)
    assert(sig["maxOutputBytes"].is_a?(Integer) && sig["maxOutputBytes"].positive?)
  end

  def test_conventions_shape
    convs = data["conventions"]

    assert_kind_of(Array, convs)
    convs.each { |c| assert(c.is_a?(String) && !c.empty?) }
    assert(convs.any? { |c| c.include?("Minitest") && c.include?("RSpec") })
  end

  def test_commands_include_minitest_and_security_audit
    cmds = data["commands"]

    assert_equal(%w[bin/rails test], cmds["test_minitest"])
    assert_equal(%w[bundle exec bundler-audit check], cmds["audit"])
  end

  private

  def assert_argv_entry(name, argv)
    assert(name.is_a?(String) && !name.empty?)
    assert_kind_of(Array, argv)
    assert(argv.all? { |a| a.is_a?(String) && !a.empty? })
  end
end
