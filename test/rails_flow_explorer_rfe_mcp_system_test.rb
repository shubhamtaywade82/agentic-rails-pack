# frozen_string_literal: true

require "minitest/autorun"

# System tests for the rails-flow-explorer (rfe-mcp) catalogue entry this
# pack documents: the companion-ecosystem reference entry, the install-scope
# row, the upstream source, and the read-only classification of the eleven
# read tools and the approval-gated filesystem_write refresh tool in
# mcp/permissions.yml. The broader companion
# ecosystem surface lives in test/ruby_rails_mcp_companion_ecosystem_
# system_test.rb; the original seven-server surface lives in
# test/ruby_rails_mcp_tools_reference_system_test.rb. rfe-mcp gets its own
# file so each class stays within its size budget.
class RailsFlowExplorerRfeMcpSystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  def source(path)
    File.read(File.join(ROOT, path), encoding: "UTF-8")
  end

  def guide
    @guide ||= source("skills/agent-workflow/references/ruby-rails-mcp-tools.md")
  end

  def policy
    source("mcp/permissions.yml")
  end

  def test_reference_catalogues_rails_flow_explorer_as_introspection_alternative
    assert_includes(guide, "rails-flow-explorer (`rfe-mcp`)")
  end

  def test_reference_documents_rails_flow_explorer_read_only_contract
    assert_includes(guide, "Twelve `rfe_*` tools")
    assert_includes(guide, "rfe-mcp --check")
    assert_includes(guide, "static call paths are never labelled as runtime traces")
  end

  def test_install_scope_table_and_upstream_sources_include_rfe_mcp
    assert_includes(guide, "`rfe-mcp` (rails-flow-explorer)")
    assert_includes(guide, "https://github.com/shubhamtaywade82/rails-flow-explorer")
  end

  def test_permissions_policy_classifies_the_rails_flow_explorer_server
    assert_includes(policy, "rails-flow-explorer:")
  end

  def test_permissions_policy_classifies_every_rails_flow_explorer_tool
    %w[rfe_list_repositories rfe_search_feature rfe_get_feature_graph
       rfe_get_symbol rfe_get_source rfe_find_path rfe_impact_analysis
       rfe_explain_edge rfe_get_changed_impact rfe_refresh_graph
       rfe_get_capabilities rfe_health].each do |tool|
      assert_includes(policy, tool)
    end
    # Graph/symbol/search/impact reads map to metadata_read, bounded source
    # reads to source_read, and the one mutating tool (RFE cache refresh) to
    # filesystem_write so it stays approval-gated, mirroring the kit's
    # code_index.refresh gate.
    assert_includes(policy, "rfe_get_source: source_read")
    assert_includes(policy, "rfe_refresh_graph: filesystem_write")
  end

  def test_validator_executes_this_system_test
    assert_includes(source("bin/validate"), "test/rails_flow_explorer_rfe_mcp_system_test.rb")
  end
end
