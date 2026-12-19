# frozen_string_literal: true

require "minitest/autorun"
require "open3"
require "yaml"

class SkillRoutingSystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  def test_routing_quality_audit_passes
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT, "scripts", "audit_skill_routing.rb"),
      chdir: ROOT,
    )

    assert_predicate(status, :success?, "#{stdout}\n#{stderr}")
    assert_includes(stdout, "Skill routing quality audit passed.")
  end

  def test_cases_reference_registered_skills
    manifest = YAML.safe_load(File.read(File.join(ROOT, "skill-manifest.yml"), encoding: "UTF-8"))
    cases = YAML.safe_load(File.read(File.join(ROOT, "router", "ROUTING_CASES.yml"),
                                     encoding: "UTF-8"))
    skills = manifest.fetch("skills").keys

    Array(cases.fetch("cases")).each do |entry|
      (Array(entry.fetch("primary_skills")) + Array(entry.fetch("secondary_skills"))).each do |skill|
        assert_includes(skills, skill)
      end
    end
  end

  def test_agent_workflow_explains_primary_secondary_ownership
    workflow = File.read(
      File.join(ROOT, "skills", "agent-workflow", "SKILL.md"),
      encoding: "UTF-8",
    )

    assert_includes(workflow, "Primary skill")
    assert_includes(workflow, "Secondary skills")
    assert_includes(workflow, "routing quality")
    assert_includes(workflow, "Do not choose a skill only because a trigger token appears")
  end

  def test_routing_cases_cover_high_risk_overlaps
    cases = YAML.safe_load(
      File.read(File.join(ROOT, "router", "ROUTING_CASES.yml"), encoding: "UTF-8"),
    )

    boundaries = Array(cases.fetch("cases")).map { |entry| entry.fetch("boundary") }

    %w[
      authentication-vs-authorization
      authorization-vs-background-execution
      api-vs-security
      performance-vs-persistence
      caching-vs-authorization
      encryption-vs-operations
    ].each { |boundary| assert_includes(boundaries, boundary) }
  end

  def test_mcp_routing_precision_on_consolidated_overlap_cases
    require_relative("../lib/ruby_agent_skills/mcp_server")
    manifest = YAML.safe_load(File.read(File.join(ROOT, "skill-manifest.yml"), encoding: "UTF-8"))
    cases = YAML.safe_load(File.read(File.join(ROOT, "router", "ROUTING_CASES.yml"),
                                     encoding: "UTF-8"))
                .fetch("cases").to_h do |entry|
      [entry.fetch("id"), entry]
    end

    expected_cases = %w[
      password-recovery-not-authorization
      tenant-scoped-resource-access
      delayed-resource-authorization
      branch-review-standards-and-spec
      ai-code-review-generated-change
      diff-simplification-review
    ]
    mismatches = expected_cases.filter_map do |id|
      routing_case = cases.fetch(id)
      actual = RubyAgentSkills::MCP::Routing.route(manifest, routing_case.fetch("prompt"),
                                                   nil)[:primary]
      next if routing_case.fetch("primary_skills").include?(actual)

      "#{id}: expected #{routing_case.fetch('primary_skills').inspect}, got #{actual.inspect}"
    end

    assert_empty(mismatches)
  end

  def test_validator_executes_this_system_test
    validator = File.read(File.join(ROOT, "bin", "validate"), encoding: "UTF-8")

    assert_includes(validator, "test/skill_routing_system_test.rb")
  end
end
