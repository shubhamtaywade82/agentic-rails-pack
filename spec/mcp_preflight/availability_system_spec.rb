# frozen_string_literal: true

require_relative "../support/mcp_preflight_test_case"

RSpec.describe("McpPreflightAvailabilitySystem") do
  include McpPreflightTestCase

  it "non mapping mcp server registry is reported unavailable" do
    config_path = File.join(tmpdir, "invalid-mcp.json")
    File.write(config_path, JSON.generate("mcpServers" => []), encoding: "UTF-8")
    probe = RubyAgentSkills::MCPPreflight::ServerProbe.new(
      config_path:,
      server: "rails",
      cwd: nil,
      timeout: 1,
    )

    error = capture_preflight_error { probe.call }

    expect(error).to(be_a(RubyAgentSkills::MCPPreflight::Error))
    expect(error.code).to(eq("invalid_client_config"))
  end

  it "server registration rejects ambiguous transports" do
    registration = { "command" => "ruby", "url" => "https://example.com/mcp" }
    result = probe_server_registration(registration)

    expect(result[:status]).to(eq("unavailable"))
    expect(result[:transport]).to(eq("unknown"))
  end

  it "missing server registration is distinct from an unhealthy server" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "schema_graph",
      tools: %w[schema_graph],
      omit_server_config: true,
    )

    expect(result.dig(:health, :status)).to(eq("unavailable"))
    expect(result.dig(:health, :configured)).to(be_falsey)
  end

  it "unresponsive stdio server is reported unavailable" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "schema_graph",
      tools: %w[schema_graph],
      exit_early: true,
    )

    expect(result.dig(:health, :status)).to(eq("unavailable"))
    expect(result.dig(:health, :configured)).to(be_truthy)
    expect(result.dig(:health, :reason)).to(include("server_exited"))
  end

  it "tool missing from live tools list is unavailable" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "query_database",
      tools: %w[schema_graph],
    )

    expect(result[:decision]).to(eq("unavailable"))
    expect(result.dig(:health, :status)).to(eq("healthy"))
  end

  it "production is denied even for read only capabilities" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "schema_graph",
      tools: %w[schema_graph],
      environment: "production",
    )

    expect(result.dig(:health, :status)).to(eq("not_checked"))
    expect(result[:decision]).to(eq("denied"))
    expect(result[:reason]).to(include("production environment"))
  end

  it "preflight requires explicit confirmation before starting a server" do
    error = capture_preflight_error do
      run_preflight(
        server: "ask-rails-harness",
        tool: "schema_graph",
        tools: %w[schema_graph],
        probe: false,
      )
    end

    expect(error).to(be_a(RubyAgentSkills::MCPPreflight::Error))
    expect(error.code).to(eq("probe_confirmation_required"))
  end

  it "invalid environment is rejected" do
    error = capture_preflight_error do
      run_preflight(
        server: "rails",
        tool: "schema_graph",
        tools: %w[schema_graph],
        environment: "prodution",
      )
    end

    expect(error).to(be_a(RubyAgentSkills::MCPPreflight::Error))
    expect(error.code).to(eq("unknown_environment"))
  end

  private

  def probe_server_registration(registration)
    path = File.join(tmpdir, "custom-mcp.json")
    config = { "mcpServers" => { "rails" => registration } }
    File.write(path, JSON.generate(config))
    RubyAgentSkills::MCPPreflight::ServerProbe.new(
      config_path: path, server: "rails", cwd: nil, timeout: 1,
    ).call
  end
end
