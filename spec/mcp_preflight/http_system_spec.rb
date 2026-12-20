# frozen_string_literal: true

require_relative "../support/mcp_preflight_test_case"

class McpPreflightFakeHttpTransport
  attr_reader :notified

  def initialize(tools: [], supports_tools: true, modern_discovery_supported: true)
    @tools = tools
    @supports_tools = supports_tools
    @modern_discovery_supported = modern_discovery_supported
  end

  def post(method, _params, _id, **_options)
    case method
    when "server/discover" then discovery_response
    when "initialize" then initialize_response
    when "tools/list" then tools_response
    end
  end

  def notify_initialized
    @notified = true
  end

  private

  def discovery_response
    return { error: { "code" => -32_601 } } unless @modern_discovery_supported

    { result: discovery_result }
  end

  def discovery_result
    {
      "resultType" => "complete",
      "supportedVersions" => ["2026-07-28"],
      "capabilities" => { "tools" => {} },
      "cacheScope" => "public",
      "ttlMs" => 30_000,
      "_meta" => discovery_metadata,
    }
  end

  def discovery_metadata
    {
      "io.modelcontextprotocol/serverInfo" => {
        "name" => "modern-http",
        "version" => "2.0",
      },
    }
  end

  def initialize_response
    capabilities = @supports_tools ? { "tools" => {} } : {}
    {
      result: {
        "protocolVersion" => "2025-11-25",
        "capabilities" => capabilities,
        "serverInfo" => { "name" => "legacy-http", "version" => "1.0" },
      },
    }
  end

  def tools_response
    { result: { "tools" => @tools.map { |name| { "name" => name } } } }
  end
end

RSpec.describe("McpPreflightHttpSystem") do
  include McpPreflightTestCase

  it "legacy http probe initializes and lists tools" do
    transport = McpPreflightFakeHttpTransport.new(tools: %w[schema_graph run_tests])
    result = RubyAgentSkills::MCPPreflight::LegacyHttpProbe.new(transport).call

    expect(result[:protocol_version]).to(eq("2025-11-25"))
    expect(result[:tools]).to(eq(%w[run_tests schema_graph]))
    expect(transport.notified).to(be_truthy)
  end

  it "legacy http probe reports server info" do
    expect(legacy_http_result.dig(:server_info, :name)).to(eq("legacy-http"))
  end

  def legacy_http_result
    transport = McpPreflightFakeHttpTransport.new(tools: %w[schema_graph run_tests])
    RubyAgentSkills::MCPPreflight::LegacyHttpProbe.new(transport).call
  end

  it "modern http probe reports server and tool inventory" do
    probe = http_probe("https://example.com/mcp")
    transport = McpPreflightFakeHttpTransport.new(tools: %w[schema_graph run_tests])
    probe.instance_variable_set(:@transport, transport)

    result = probe.call

    expect(result[:status]).to(eq("healthy"))
    expect(result.dig(:server_info, :name)).to(eq("modern-http"))
    expect(result[:tools]).to(eq(%w[run_tests schema_graph]))
  end

  it "http probe falls back when modern discovery is not supported" do
    probe = http_probe("https://example.com/mcp")
    transport = McpPreflightFakeHttpTransport.new(
      tools: %w[schema_graph run_tests],
      modern_discovery_supported: false,
    )
    probe.instance_variable_set(:@transport, transport)

    result = probe.call

    expect(result[:protocol_version]).to(eq("2025-11-25"))
    expect(result.dig(:server_info, :name)).to(eq("legacy-http"))
  end

  it "legacy http probe skips tool list without tools capability" do
    transport = McpPreflightFakeHttpTransport.new(supports_tools: false)
    result = RubyAgentSkills::MCPPreflight::LegacyHttpProbe.new(transport).call

    expect(result[:tools]).to(be_empty)
    expect(result[:status]).to(eq("healthy"))
  end

  it "http mcp url rejects embedded credentials" do
    error = capture_preflight_error do
      http_probe("https://user:secret@example.com/mcp").__send__(:validate_url!)
    end

    expect(error).to(be_a(RubyAgentSkills::MCPPreflight::Error))
    expect(error.code).to(eq("unsafe_url"))
  end

  it "http mcp url rejects fragments" do
    error = capture_preflight_error do
      http_probe("https://example.com/mcp#fragment").__send__(:validate_url!)
    end

    expect(error).to(be_a(RubyAgentSkills::MCPPreflight::Error))
    expect(error.code).to(eq("unsafe_url"))
  end
end
