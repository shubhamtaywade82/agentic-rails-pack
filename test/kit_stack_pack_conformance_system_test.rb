# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require "fileutils"
require_relative "../scripts/kit_stack_pack_conformance"

# Failure-mode coverage for the kit stack pack conformance mirror. The kit's zod schema is the
# authority; these tests pin the refusals this repository promises locally, so a drift in pack.yml
# fails bin/validate before it reaches the kit.
class KitStackPackConformanceSystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  DIR = KitStackPackConformance::PACK_DIR_NAME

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
      "id" => DIR,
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

  def errors(pack, dir: DIR)
    KitStackPackConformance.errors_for(pack, dir_name: dir)
  end

  def test_shipped_pack_conforms_to_the_kit_shape
    assert_equal([], KitStackPackConformance.run(ROOT))
  end

  def test_valid_base_pack_has_no_errors
    assert_equal([], errors(valid_pack))
  end

  def test_id_must_equal_the_directory_name
    assert_includes(errors(valid_pack, dir: "other-name").join, "must equal the directory name")
  end

  def test_unknown_top_level_key_is_refused_because_the_kit_schema_is_strict
    pack = valid_pack.merge("api_version" => 1)

    assert_includes(errors(pack).join, 'unknown key "api_version" in top level')
  end

  def test_detection_stack_must_be_declared_in_stacks
    pack = valid_pack.merge("detection" => [{ "stack" => "undeclared",
                                              "requires" => { "exists" => "x" } }])

    assert_includes(errors(pack).join, "is not declared in stacks")
  end

  def test_when_must_name_a_declared_tool
    pack = valid_pack
    pack["commands"]["test"] = [{ "when" => "minitest", "argv" => ["bin/rails", "test"] }]

    assert_includes(errors(pack).join, "names no declared tool")
  end

  def test_supersedes_may_not_name_the_packs_own_stack
    pack = valid_pack.merge("supersedes" => ["agentic-rails"])

    assert_includes(errors(pack).join, "names one of this pack's own stacks")
  end

  def test_argv_must_be_an_array_of_strings_not_a_shell_string
    pack = valid_pack
    pack["commands"]["test"] = [{ "argv" => "bin/rails test" }]

    assert_includes(errors(pack).join, "argv must be a non-empty array")
  end

  def test_argv_entries_must_be_non_empty_strings
    pack = valid_pack
    pack["commands"]["test"] = [{ "argv" => ["bin/rails", ""] }]

    assert_includes(errors(pack).join, "argv must contain only non-empty strings")
  end

  def test_unknown_command_step_is_refused
    pack = valid_pack
    pack["commands"]["deploy"] = [{ "argv" => %w[cap production deploy] }]

    assert_includes(errors(pack).join, 'unknown key "deploy" in commands')
  end

  def test_code_intelligence_keys_are_closed
    pack = valid_pack
    pack["codeIntelligence"]["token"] = "secret"

    assert_includes(errors(pack).join, 'unknown key "token" in codeIntelligence')
  end

  def test_version_must_be_semver
    assert_includes(errors(valid_pack.merge("version" => "one")).join, "must be semver")
  end

  def test_scanner_policy_is_not_a_pack_field
    pack = valid_pack.merge("review" => { "scanners" => [] })

    assert_includes(errors(pack).join, 'unknown key "review"')
  end
end

# File-level refusals: the retired manifest, a missing pack.yml, and YAML the kit would not parse
# as plain data.
class KitStackPackRunSystemTest < Minitest::Test
  DIR = KitStackPackConformance::PACK_DIR_NAME

  def test_retired_manifest_yml_is_refused_when_present
    Dir.mktmpdir do |root|
      FileUtils.mkdir_p(File.join(root, "stack-pack"))
      File.write(File.join(root, "stack-pack", "manifest.yml"), "api_version: 1\n")

      assert_includes(KitStackPackConformance.run(root).join,
                      "retired stack-pack/manifest.yml is present")
    end
  end

  def test_missing_pack_yml_is_reported_not_skipped
    Dir.mktmpdir do |root|
      assert_includes(KitStackPackConformance.run(root).join, "missing")
    end
  end

  def test_yaml_aliases_are_refused_because_the_kit_parses_plain_data
    Dir.mktmpdir do |root|
      dir = File.join(root, "stack-pack", DIR)
      FileUtils.mkdir_p(dir)
      File.write(File.join(dir, "pack.yml"), "base: &b {x: 1}\nother: *b\n")

      assert_includes(KitStackPackConformance.run(root).join, "does not parse")
    end
  end
end
