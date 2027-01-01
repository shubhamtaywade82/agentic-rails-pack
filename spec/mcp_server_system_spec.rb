# frozen_string_literal: true

require_relative "../lib/ruby_agent_skills/mcp_server"

RSpec.describe("McpServerSystem") do
  let(:server) { RubyAgentSkills::MCP::Server.new(root: ROOT_DIR) }

  it "tool definitions cover the contract surface" do
    names = server.tool_definitions.map { |tool| tool[:name] }
    expected = %w[list_skills get_skill route_prompt list_companions route_cross_pack]

    expect(names.sort).to(eq(expected.sort))
    server.tool_definitions.each do |tool|
      expect(tool[:inputSchema]).to(be_a(Hash))
      expect(tool[:description]).not_to(be_empty)
    end
  end

  it "route prompt returns primary and secondaries" do
    result = server.call_tool("route_prompt", { "prompt" => "add a migration with an index" })

    expect(result[:primary]).to(eq("rails-active-record"))
    expect(result[:secondaries]).to(include("rails-data-modeling"))
    expect(result[:candidates].length).to(be >= 1)
  end

  it "route prompt reports the active language" do
    result = server.call_tool("route_prompt",
                              { "prompt" => "add a migration", "file" => "app/models/order.rb" })

    expect(result[:active_language]).to(eq("ruby"))
  end

  it "route prompt without a file has no active language" do
    result = server.call_tool("route_prompt", { "prompt" => "add a migration" })

    expect(result[:active_language]).to(be_nil)
  end

  it "get skill returns text and unknown raises" do
    skill = server.call_tool("get_skill", { "name" => "rails-node-integration" })

    expect(skill[:text]).to(match(/^name: rails-node-integration$/))
    expect(skill[:path]).to(eq("skills/rails-node-integration/SKILL.md"))
    expect { server.call_tool("get_skill", { "name" => "no-such-skill" }) }.to(raise_error(RubyAgentSkills::MCP::ToolError))
  end

  it "list companions declares both companion packs" do
    result = server.call_tool("list_companions", {})
    packs = result[:companions].map { |companion| companion["pack"] }

    expect(packs).to(include("node-agent-skills"))
    expect(packs).to(include("react-agent-skills"))
  end

  it "list companions declares the rails seam contracts" do
    result = server.call_tool("list_companions", {})
    boundaries = result[:seam_contracts].map { |contract| contract["boundary"] }

    expect(boundaries).to(include("rails-to-node-backend"))
    expect(boundaries).to(include("rails-to-react-client"))
  end

  it "route cross pack routes this pack first" do
    result = server.call_tool("route_cross_pack", { "prompt" => "add a migration with an index" })

    expect(result[:packs]).not_to(be_empty)
    expect(result[:packs].first[:pack][:name]).to(eq("agentic-rails-pack"))
  end

  it "route cross pack reports primary and seam recommendation" do
    result = server.call_tool("route_cross_pack", { "prompt" => "add a migration with an index" })

    expect(result[:primary]).not_to(be_nil)
    expect(result[:seam]).to(be_a(Hash))
    expect(result[:seam][:recommended]).to(satisfy { |value| [true, false].include?(value) })
  end

  it "negotiates supported protocol versions and never echoes unsupported ones" do
    modern = RubyAgentSkills::MCP::Protocol.dispatch(
      server,
      { "id" => 1, "method" => "initialize", "params" => { "protocolVersion" => "2025-11-25" } },
    )
    legacy = RubyAgentSkills::MCP::Protocol.dispatch(
      server,
      { "id" => 2, "method" => "initialize", "params" => { "protocolVersion" => "2024-11-05" } },
    )
    unsupported = RubyAgentSkills::MCP::Protocol.dispatch(
      server,
      { "id" => 3, "method" => "initialize", "params" => { "protocolVersion" => "2099-01-01" } },
    )
    tools = RubyAgentSkills::MCP::Protocol.dispatch(server, { "id" => 4, "method" => "tools/list" })

    expect(modern.dig(:result, :protocolVersion)).to(eq("2025-11-25"))
    expect(legacy.dig(:result, :protocolVersion)).to(eq("2024-11-05"))
    expect(unsupported.dig(:result, :protocolVersion)).to(eq("2025-11-25"))
    expect(tools.dig(:result, :tools).map { |tool| tool[:name] }).to(
      contain_exactly("list_skills", "get_skill", "route_prompt", "list_companions", "route_cross_pack"),
    )
  end

  it "validator executes this system test" do
    validate = File.read(File.join(ROOT_DIR, "bin", "validate"))

    expect(validate).to(include("bundle exec rspec"))
  end
end
