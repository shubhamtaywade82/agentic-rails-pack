# frozen_string_literal: true

require "fileutils"
require "json"
require "rbconfig"
require "tmpdir"
require_relative "../../lib/ruby_agent_skills/mcp_preflight"

module McpPreflightTestCase
  POLICY = File.join(ROOT_DIR, "mcp", "permissions.yml")

  def self.included(base)
    base.let(:tmpdir) { Dir.mktmpdir("mcp-preflight") }
    base.after do
      FileUtils.remove_entry(tmpdir) if File.directory?(tmpdir)
    end
  end

  private

  def run_preflight(options)
    config_path = File.join(tmpdir, "mcp.json")
    counter_path = File.join(tmpdir, "probe-count")
    registration = fake_registration(options, counter_path)
    write_client_config(config_path, options.fetch(:server), registration, options)
    RubyAgentSkills::MCPPreflight::Runner.new(runner_options(options, config_path)).call
  end

  def fake_registration(options, counter_path)
    {
      "command" => RbConfig.ruby,
      "args" => [File.join(ROOT_DIR, "spec", "fixtures", "mcp_preflight_fake_server.rb")],
      "env" => {
        "MCP_PREFLIGHT_CALLS" => counter_path,
        "MCP_PREFLIGHT_FAKE_SERVER_OPTIONS" => JSON.generate(fake_options(options)),
      },
    }
  end

  def fake_options(options)
    keys = %i[
      modern exit_early supported_versions supports_tools tool_pages
      silence_first_discovery tools
    ]
    keys.each_with_object({}) do |key, result|
      result[key.to_s] = options[key] if options.key?(key)
    end
  end

  def write_client_config(path, server, registration, options)
    servers = options[:omit_server_config] ? {} : { server => registration }
    File.write(path, JSON.generate("mcpServers" => servers), encoding: "UTF-8")
  end

  def runner_options(options, config_path)
    defaults = { profile: "inspect", environment: "development", isolated: false, probe: true }
    options = defaults.merge(options)
    options.slice(:server, :tool, :profile, :environment, :isolated, :probe).merge(
      config_path:, policy_path: POLICY, timeout: 2,
    )
  end

  def capture_preflight_error
    yield
    nil
  rescue RubyAgentSkills::MCPPreflight::Error => e
    e
  end

  def expect_modern_probe_result(result)
    expect(result.dig(:health, :status)).to(eq("healthy"))
    expect(result.dig(:health, :configured)).to(be_truthy)
    expect(result.dig(:health, :protocol_version)).to(eq("2026-07-28"))
    expect_modern_probe_metadata(result)
    expect_modern_probe_decision(result)
  end

  def expect_modern_probe_metadata(result)
    expect(result.dig(:health, :server_info, :name)).to(eq("test-server"))
    expect(result.dig(:health, :tools)).to(include("schema_graph"))
  end

  def expect_modern_probe_decision(result)
    expect(result[:decision]).to(eq("allowed"))
    expect(result[:tool_invoked]).to(be_falsey)
  end

  def write_hard_deny_policy(path)
    fixture = File.join(ROOT_DIR, "spec", "fixtures", "mcp_preflight_hard_deny.yml")
    FileUtils.cp(fixture, path)
  end

  def http_probe(url)
    RubyAgentSkills::MCPPreflight::StreamableHttpProbe.new({ "url" => url }, timeout: 1)
  end
end
