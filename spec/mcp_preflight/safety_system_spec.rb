# frozen_string_literal: true

require_relative "../support/mcp_preflight_test_case"

RSpec.describe("McpPreflightSafetySystem") do
  include McpPreflightTestCase

  it "production access and credential export are unconditionally denied" do
    policy = hard_deny_policy

    %w[open_production export_credentials].each do |tool|
      expect(hard_deny_decision(policy, tool)).to(eq("denied"))
    end
  end

  def hard_deny_policy
    path = File.join(tmpdir, "hard-deny.yml")
    write_hard_deny_policy(path)
    RubyAgentSkills::MCPPreflight::Policy.new(path)
  end

  def hard_deny_decision(policy, tool)
    policy.evaluate(
      server: "example",
      tool:,
      profile: "maintenance",
      environment: "development",
      isolated: true,
    ).fetch(:decision)
  end

  it "remote plain http is rejected before network access" do
    error = capture_preflight_error do
      http_probe("http://example.com/mcp").call
    end
    expect(error).to(be_a(RubyAgentSkills::MCPPreflight::Error))
    expect(error.code).to(eq("unsafe_url"))
  end

  it "ipv6 loopback plain http is allowed" do
    expect(http_probe("http://[::1]:3000/mcp").__send__(:validate_url!)).to(be_nil)
  end

  it "policy rejects a non deny unknown tool default" do
    policy_path = File.join(tmpdir, "unsafe-policy.yml")
    policy = File.read(McpPreflightTestCase::POLICY, encoding: "UTF-8")
                 .sub("unknown_tool: deny", "unknown_tool: allow")
    File.write(policy_path, policy, encoding: "UTF-8")

    error = capture_preflight_error do
      RubyAgentSkills::MCPPreflight::Policy.new(policy_path)
    end

    expect(error).to(be_a(RubyAgentSkills::MCPPreflight::Error))
    expect(error.code).to(eq("invalid_policy"))
  end

  it "validator executes this system test" do
    validate = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validate).to(include("test/mcp_preflight_system_test.rb"))
  end
end
