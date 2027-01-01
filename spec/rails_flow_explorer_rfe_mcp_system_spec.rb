# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsFlowExplorerRfeMcpSystem") do
  def source(path)
    File.read(File.join(ROOT_DIR, path), encoding: "UTF-8")
  end

  let(:guide) { source("skills/agent-workflow/references/ruby-rails-mcp-tools.md") }
  let(:policy) { source("mcp/permissions.yml") }
  let(:parsed_policy) { YAML.safe_load(policy) }

  it "reference catalogues rails flow explorer as introspection alternative" do
    expect(guide).to(include("rails-flow-explorer (`rfe-mcp`)"))
  end

  it "reference documents rails flow explorer read only contract" do
    expect(guide).to(include("23 `rfe_*` tools"))
    expect(guide).to(include("rfe-mcp --check"))
    expect(guide).to(include("static call paths are never labelled as runtime traces"))
    expect(guide).to(include("regardless of server-provided `readOnlyHint: true`"))
  end

  it "install scope table and upstream sources include rfe mcp" do
    expect(guide).to(include("`rfe-mcp` (rails-flow-explorer)"))
    expect(guide).to(include("https://github.com/shubhamtaywade82/rails-flow-explorer"))
  end

  it "permissions policy classifies the rails flow explorer and agentic rails pack servers" do
    expect(policy).to(include("rails-flow-explorer:"))
    expect(policy).to(include("agentic-rails-pack:"))
  end

  it "permissions policy classifies all 23 rails flow explorer tools and 5 pack tools" do
    rfe_tools = parsed_policy.dig("servers", "rails-flow-explorer", "tools")
    pack_tools = parsed_policy.dig("servers", "agentic-rails-pack", "tools")
    expected_rfe = %w[
      rfe_list_repositories rfe_get_repository rfe_search_feature rfe_get_feature_graph
      rfe_get_symbol rfe_get_source rfe_find_path rfe_impact_analysis
      rfe_explain_edge rfe_get_changed_impact rfe_refresh_graph
      rfe_get_capabilities rfe_health rfe_dependency_cycles rfe_solid_audit
      rfe_design_patterns rfe_dead_code rfe_complexity_report rfe_quality_gate
      rfe_test_quality rfe_rubycritic_report rfe_external_quality_report
      rfe_rails_checks_report
    ]

    expect(rfe_tools.keys).to(match_array(expected_rfe))
    expect(rfe_tools["rfe_get_source"]).to(eq("source_read"))
    expect(rfe_tools["rfe_refresh_graph"]).to(eq("filesystem_write"))
    %w[rfe_rubycritic_report rfe_external_quality_report rfe_rails_checks_report].each do |tool|
      expect(rfe_tools[tool]).to(eq("test_execution"))
    end
    expect(pack_tools).to(eq(
                            "list_skills" => "metadata_read",
                            "get_skill" => "metadata_read",
                            "route_prompt" => "metadata_read",
                            "list_companions" => "metadata_read",
                            "route_cross_pack" => "metadata_read",
                          ))
  end

  it "validator executes this system test" do
    expect(source("bin/validate")).to(include("bundle exec rspec"))
  end
end
