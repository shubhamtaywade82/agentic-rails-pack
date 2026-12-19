# frozen_string_literal: true

RSpec.describe "RailsFlowExplorerRfeMcpSystem" do
  ROOT_087fe7 = File.expand_path("..", __dir__)

  def source(path)
    File.read(File.join(ROOT_087fe7, path), encoding: "UTF-8")
  end

  let(:guide) { source("skills/agent-workflow/references/ruby-rails-mcp-tools.md") }
  let(:policy) { source("mcp/permissions.yml") }

  it "reference catalogues rails flow explorer as introspection alternative" do
    expect(guide).to include("rails-flow-explorer (`rfe-mcp`)")
  end

  it "reference documents rails flow explorer read only contract" do
    expect(guide).to include("Twelve `rfe_*` tools")
    expect(guide).to include("rfe-mcp --check")
    expect(guide).to include("static call paths are never labelled as runtime traces")
  end

  it "install scope table and upstream sources include rfe mcp" do
    expect(guide).to include("`rfe-mcp` (rails-flow-explorer)")
    expect(guide).to include("https://github.com/shubhamtaywade82/rails-flow-explorer")
  end

  it "permissions policy classifies the rails flow explorer server" do
    expect(policy).to include("rails-flow-explorer:")
  end

  it "permissions policy classifies every rails flow explorer tool" do
    %w[rfe_list_repositories rfe_search_feature rfe_get_feature_graph
       rfe_get_symbol rfe_get_source rfe_find_path rfe_impact_analysis
       rfe_explain_edge rfe_get_changed_impact rfe_refresh_graph
       rfe_get_capabilities rfe_health].each do |tool|
      expect(policy).to include(tool)
    end
    expect(policy).to include("rfe_get_source: source_read")
    expect(policy).to include("rfe_refresh_graph: filesystem_write")
  end

  it "validator executes this system test" do
    expect(source("bin/validate")).to include("test/rails_flow_explorer_rfe_mcp_system_test.rb")
  end
end
