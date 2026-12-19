# frozen_string_literal: true

require "open3"
require "rbconfig"
require "yaml"

RSpec.describe "SkillRoutingSystem" do
  ROOT_c51d4b = File.expand_path("..", __dir__)

  it "routing quality audit passes" do
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT_c51d4b, "scripts", "audit_skill_routing.rb"),
      chdir: ROOT_c51d4b
    )

    expect(status).to be_success, "#{stdout}\n#{stderr}"
    expect(stdout).to include("Skill routing quality audit passed.")
  end

  it "cases reference registered skills" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_c51d4b, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    cases = YAML.safe_load(File.read(File.join(ROOT_c51d4b, "router", "ROUTING_CASES.yml"),
                                     encoding: "UTF-8"))
    skills = manifest.fetch("skills").keys

    Array(cases.fetch("cases")).each do |entry|
      (Array(entry.fetch("primary_skills")) + Array(entry.fetch("secondary_skills"))).each do |skill|
        expect(skills).to include(skill)
      end
    end
  end

  it "agent workflow explains primary secondary ownership" do
    workflow = File.read(
      File.join(ROOT_c51d4b, "skills", "agent-workflow", "SKILL.md"),
      encoding: "UTF-8"
    )

    expect(workflow).to include("Primary skill")
    expect(workflow).to include("Secondary skills")
    expect(workflow).to include("routing quality")
    expect(workflow).to include("Do not choose a skill only because a trigger token appears")
  end

  it "routing cases cover high risk overlaps" do
    cases = YAML.safe_load(
      File.read(File.join(ROOT_c51d4b, "router", "ROUTING_CASES.yml"), encoding: "UTF-8")
    )

    boundaries = Array(cases.fetch("cases")).map { |entry| entry.fetch("boundary") }

    %w[
      authentication-vs-authorization
      authorization-vs-background-execution
      api-vs-security
      performance-vs-persistence
      caching-vs-authorization
      encryption-vs-operations
    ].each { |boundary| expect(boundaries).to include(boundary) }
  end

  it "mcp routing precision on consolidated overlap cases" do
    require_relative "../lib/ruby_agent_skills/mcp_server"
    manifest = YAML.safe_load(File.read(File.join(ROOT_c51d4b, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    cases = YAML.safe_load(File.read(File.join(ROOT_c51d4b, "router", "ROUTING_CASES.yml"),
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

    expect(mismatches).to be_empty
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_c51d4b, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/skill_routing_system_test.rb")
  end
end
