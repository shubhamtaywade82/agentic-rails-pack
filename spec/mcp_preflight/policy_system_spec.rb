# frozen_string_literal: true

require_relative "../support/mcp_preflight_test_case"

RSpec.describe("McpPreflightPolicySystem") do
  include McpPreflightTestCase

  it "database reads require human approval under inspect profile" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "query_database",
      tools: %w[query_database],
    )

    expect(result.dig(:health, :status)).to(eq("healthy"))
    expect(result[:decision]).to(eq("approval_required"))
    expect(result[:capability]).to(eq("application_data_read"))
  end

  it "model reads require human approval under inspect profile" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "read_model",
      tools: %w[read_model],
    )

    expect(result[:decision]).to(eq("approval_required"))
    expect(result[:capability]).to(eq("application_data_read"))
  end

  it "test execution requires an isolated test environment" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "run_tests",
      tools: %w[run_tests],
      profile: "test",
      environment: "test",
      isolated: true,
    )

    expect(result[:decision]).to(eq("allowed"))
    expect(result[:capability]).to(eq("test_execution"))
  end

  it "test execution is denied without isolation" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "run_tests",
      tools: %w[run_tests],
      profile: "test",
      environment: "test",
    )

    expect(result[:decision]).to(eq("denied"))
    expect(result[:reason]).to(include("isolated environment"))
  end

  it "shell execution requires isolation and then human approval" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "run_command",
      tools: %w[run_command],
      profile: "maintenance",
      isolated: true,
    )

    expect(result[:decision]).to(eq("approval_required"))
    expect(result[:capability]).to(eq("shell_execution"))
  end

  it "unclassified tool is denied without starting server" do
    result = run_preflight(
      server: "ask-rails-harness",
      tool: "new_sensitive_tool",
      tools: %w[new_sensitive_tool],
    )

    expect(result.dig(:health, :status)).to(eq("not_checked"))
    expect(result[:decision]).to(eq("denied"))
    expect(result[:reason]).to(include("unclassified"))
  end

  it "alias capability navigate is allowed under browser automation profile" do
    result = run_preflight(
      server: "playwright",
      tool: "navigate",
      tools: %w[navigate],
      profile: "browser_automation",
    )

    expect(result.dig(:health, :status)).to(eq("healthy"))
    expect(result[:decision]).to(eq("allowed"))
    expect(result[:capability]).to(eq("browser_automation"))
  end

  it "alias capability navigate is denied under version control profile" do
    result = run_preflight(
      server: "playwright",
      tool: "navigate",
      tools: %w[navigate],
      profile: "version_control",
    )

    expect(result[:decision]).to(eq("denied"))
    expect(result[:capability]).to(eq("source_read"))
    expect(result[:reason]).to(include("source_read is not allowed by profile version_control"))
  end

  it "profile referenced alias execute sql stays approval required" do
    result = run_preflight(
      server: "postgres-mcp-pro",
      tool: "execute_sql",
      tools: %w[execute_sql],
      profile: "database_admin",
      isolated: true,
    )

    expect(result[:decision]).to(eq("approval_required"))
    expect(result[:capability]).to(eq("database_admin_write"))
  end
end
