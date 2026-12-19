# frozen_string_literal: true

require_relative "../lib/ruby_agent_skills/rfe_discovery_adapter"

RSpec.describe "RfeDiscoveryAdapterSystem" do
  let(:adapter) { RubyAgentSkills::RfeDiscoveryAdapter.new }

  it "available when rfe mcp installed" do
    skip "rfe-mcp not installed" unless adapter.available?

    expect(adapter).to be_available
  end

  it "introspect tools returns non empty list" do
    skip "rfe-mcp not installed" unless adapter.available?
    tools = adapter.introspect_tools

    expect(tools).to be_a(Array)
    expect(tools).not_to be_empty
  end

  it "introspected tool names are runtime rfe tools" do
    skip "rfe-mcp not installed" unless adapter.available?
    names = adapter.tool_names

    expect(names).to include("rfe_health")
    expect(names.all? { |n| n.start_with?("rfe_") }).to be true
    expect(names.size).to eq(names.uniq.size)
  end

  it "map to task impact identity and paths" do
    graph = { "nodes" => [{ "file" => "app/models/user.rb" },
                          { "file" => "app/controllers/users_controller.rb" }] }
    report = adapter.map_to_task_impact(task_id: "NEM-001", stack: "agentic-rails", graph: graph)

    expect(report["taskId"]).to eq("NEM-001")
    expect(report["stack"]).to eq("agentic-rails")
    expect(report["impact_paths"].size).to eq(2)
  end

  it "map to task impact risk and provenance" do
    graph = { "nodes" => [{ "file" => "app/models/user.rb" }] }
    report = adapter.map_to_task_impact(task_id: "NEM-001", stack: "agentic-rails", graph: graph)

    expect(%w[R0 R1 R2 R3 R4]).to include(report["risk"])
    expect(report["provenance"]).to be_a(Array)
  end

  it "session token returns nil when unavailable" do
    tok = adapter.session_token("http://127.0.0.1:1")

    expect(tok).to be_nil
  end
end
