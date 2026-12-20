# frozen_string_literal: true

require_relative "../support/mcp_preflight_test_case"

RSpec.describe("McpPreflightProtocolSystem") do
  include McpPreflightTestCase

  it "modern stdio discovery lists the live tool and allows inspection" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "schema_graph",
      tools: %w[schema_graph run_tests],
      profile: "inspect",
    )

    expect_modern_probe_result(result)
  end

  it "legacy stdio server falls back to initialize" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "schema_graph",
      tools: %w[schema_graph],
      modern: false,
    )

    expect(result.dig(:health, :status)).to(eq("healthy"))
    expect(result.dig(:health, :protocol_version)).to(eq("2025-11-25"))
    expect(result[:decision]).to(eq("allowed"))
  end

  it "discovery negotiates legacy when modern is not advertised" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "schema_graph",
      tools: %w[schema_graph],
      supported_versions: ["2025-11-25"],
    )

    expect(result.dig(:health, :status)).to(eq("healthy"))
    expect(result.dig(:health, :protocol_version)).to(eq("2025-11-25"))
    expect(result.dig(:health, :tools)).to(include("schema_graph"))
  end

  it "discovery fails closed when no client version is supported" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "schema_graph",
      tools: %w[schema_graph],
      supported_versions: ["2024-11-05"],
    )

    expect(result[:decision]).to(eq("unavailable"))
    expect(result.dig(:health, :reason)).to(include("no protocol version supported"))
  end

  it "discovery without tools capability returns healthy empty inventory" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "schema_graph",
      tools: %w[schema_graph],
      supports_tools: false,
    )

    expect(result.dig(:health, :status)).to(eq("healthy"))
    expect(result.dig(:health, :tools)).to(be_empty)
    expect(result[:decision]).to(eq("unavailable"))
  end

  it "silent legacy stdio probe restarts server for initialize" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "schema_graph",
      tools: %w[schema_graph],
      modern: false,
      silence_first_discovery: true,
    )

    expect(result.dig(:health, :status)).to(eq("healthy"))
    expect(result.dig(:health, :protocol_version)).to(eq("2025-11-25"))
    expect(result.dig(:health, :tools)).to(include("schema_graph"))
  end
end
