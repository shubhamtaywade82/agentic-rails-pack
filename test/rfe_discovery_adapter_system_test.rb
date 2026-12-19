# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/ruby_agent_skills/rfe_discovery_adapter"

class RfeDiscoveryAdapterSystemTest < Minitest::Test
  def setup
    @adapter = RubyAgentSkills::RfeDiscoveryAdapter.new
  end

  def test_available_when_rfe_mcp_installed
    skip("rfe-mcp not installed") unless @adapter.available?

    assert_predicate(@adapter, :available?)
  end

  def test_introspect_tools_returns_non_empty_list
    skip("rfe-mcp not installed") unless @adapter.available?
    tools = @adapter.introspect_tools

    assert_kind_of(Array, tools)
    refute_empty(tools)
  end

  def test_introspected_tool_names_are_runtime_rfe_tools
    skip("rfe-mcp not installed") unless @adapter.available?
    names = @adapter.tool_names

    assert_includes(names, "rfe_health", "rfe_health missing from introspected tools")
    assert(names.all? { |n| n.start_with?("rfe_") }, "non-rfe_ tool leaked")
    assert_equal(names.size, names.uniq.size, "duplicate tool names")
  end

  def test_map_to_task_impact_identity_and_paths
    graph = { "nodes" => [{ "file" => "app/models/user.rb" },
                          { "file" => "app/controllers/users_controller.rb" }] }
    report = @adapter.map_to_task_impact(task_id: "NEM-001", stack: "agentic-rails", graph:)

    assert_equal("NEM-001", report["taskId"])
    assert_equal("agentic-rails", report["stack"])
    assert_equal(2, report["impact_paths"].size)
  end

  def test_map_to_task_impact_risk_and_provenance
    graph = { "nodes" => [{ "file" => "app/models/user.rb" }] }
    report = @adapter.map_to_task_impact(task_id: "NEM-001", stack: "agentic-rails", graph:)

    assert_includes(%w[R0 R1 R2 R3 R4], report["risk"])
    assert_kind_of(Array, report["provenance"])
  end

  def test_session_token_returns_nil_when_unavailable
    # No RFE server required; just ensure no crash on refused connection.
    tok = @adapter.session_token("http://127.0.0.1:1")

    assert_nil(tok)
  end
end
