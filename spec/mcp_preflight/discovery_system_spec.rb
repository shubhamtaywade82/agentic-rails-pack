# frozen_string_literal: true

require_relative "../support/mcp_preflight_test_case"

RSpec.describe("McpPreflightDiscoverySystem") do
  include McpPreflightTestCase

  it "discovery requires supported versions and cache metadata" do
    error = capture_preflight_error do
      RubyAgentSkills::MCPPreflight::DiscoveryResult.new(
        "resultType" => "complete",
        "capabilities" => { "tools" => {} },
        "cacheScope" => "public",
        "ttlMs" => 1,
      )
    end

    expect(error).to(be_a(RubyAgentSkills::MCPPreflight::Error))
    expect(error.code).to(eq("invalid_discovery"))
  end

  it "requested tool is found on a later tools list page" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "query_database",
      tools: [],
      tool_pages: [%w[schema_graph], %w[query_database]],
    )

    expect(result.dig(:health, :status)).to(eq("healthy"))
    expect(result.dig(:health, :tools)).to(include("query_database"))
    expect(result[:decision]).to(eq("approval_required"))
  end

  it "tool inventory rejects duplicate names across pages" do
    error = capture_preflight_error do
      # rubocop:disable-next Style/CollectionMethods -- ToolInventory#collect is the library API
      RubyAgentSkills::MCPPreflight::ToolInventory.collect do |cursor, _page|
        response = { "tools" => [{ "name" => "read_model" }] }
        response["nextCursor"] = "next" unless cursor
        response
      end
    end

    expect(error).to(be_a(RubyAgentSkills::MCPPreflight::Error))
    expect(error.code).to(eq("invalid_tools_list"))
  end

  it "tool inventory rejects unbounded pagination" do
    error = capture_preflight_error do
      # rubocop:disable-next Style/CollectionMethods -- ToolInventory#collect is the library API
      RubyAgentSkills::MCPPreflight::ToolInventory.collect do |_cursor, _page|
        { "tools" => [], "nextCursor" => "again" }
      end
    end

    expect(error).to(be_a(RubyAgentSkills::MCPPreflight::Error))
    expect(error.code).to(eq("pagination_limit"))
  end
end
