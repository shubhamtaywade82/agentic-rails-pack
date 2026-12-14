# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/ruby_agent_skills/rfe_discovery_adapter"

class RfeDiscoveryAdapterSystemTest < Minitest::Test
  def setup
    @adapter = RubyAgentSkills::RfeDiscoveryAdapter.new
  end

  def test_available_when_rfe_mcp_installed
    skip "rfe-mcp not installed" unless @adapter.available?
    assert @adapter.available?
  end

  def test_introspect_tools_returns_list_without_hardcoding
    skip "rfe-mcp not installed" unless @adapter.available?
    tools = @adapter.introspect_tools
    assert_kind_of Array, tools
    refute_empty tools
    names = tools.map { |t| t["name"] }
    # RFE exposes at least the documented read tools; names come from runtime.
    assert names.include?("rfe_health"), "rfe_health missing from introspected tools"
    assert names.all? { |n| n.start_with?("rfe_") }, "non-rfe_ tool leaked"
  end

  def test_tool_names_helper
    skip "rfe-mcp not installed" unless @adapter.available?
    names = @adapter.tool_names
    assert_kind_of Array, names
    assert_equal names.size, names.uniq.size, "duplicate tool names"
  end
end