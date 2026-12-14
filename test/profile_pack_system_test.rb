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

  def test_artifact_exists_and_parses
    assert File.exist?(PATH), "profile.json missing"
    data = JSON.parse(File.read(PATH))
    assert_kind_of Hash, data
  end

  def test_required_top_level_keys
    data = JSON.parse(File.read(PATH))
    %w[id stack impactRules commands significance conventions].each do |k|
      assert data.key?(k), "missing key #{k}"
    end
  end

  def test_id_and_stack
    data = JSON.parse(File.read(PATH))
    assert_equal "agentic-rails-pack", data["id"]
    assert_equal "agentic-rails", data["stack"]
  end

  def test_impact_rules_shape
    data = JSON.parse(File.read(PATH))
    rules = data["impactRules"]
    assert_kind_of Array, rules
    refute_empty rules
    rules.each do |r|
      assert_kind_of Hash, r
      assert r.key?("pattern") && r["pattern"].is_a?(String) && !r["pattern"].empty?
      assert RISK_BANDS.include?(r["risk"]), "invalid risk band #{r['risk']}"
    end
  end

  def test_commands_shape
    data = JSON.parse(File.read(PATH))
    cmds = data["commands"]
    assert_kind_of Hash, cmds
    refute_empty cmds
    cmds.each do |name, argv|
      assert name.is_a?(String) && !name.empty?
      assert_kind_of Array, argv
      refute_empty argv
      argv.each { |a| assert a.is_a?(String) && !a.empty? }
    end
  end

  def test_significance_shape
    data = JSON.parse(File.read(PATH))
    sig = data["significance"]
    assert_kind_of Hash, sig
    if sig.key?("maxRuntimeMs")
      assert sig["maxRuntimeMs"].is_a?(Integer) && sig["maxRuntimeMs"] > 0
    end
    if sig.key?("maxOutputBytes")
      assert sig["maxOutputBytes"].is_a?(Integer) && sig["maxOutputBytes"] > 0
    end
  end

  def test_conventions_shape
    data = JSON.parse(File.read(PATH))
    convs = data["conventions"]
    assert_kind_of Array, convs
    convs.each { |c| assert c.is_a?(String) && !c.empty? }
  end
end