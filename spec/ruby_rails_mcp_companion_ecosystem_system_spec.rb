# frozen_string_literal: true

# System tests for the companion MCP ecosystem catalogue in
# skills/agent-workflow/references/ruby-rails-mcp-tools.md and the
# extended capability vocabulary in mcp-governance-and-preflight.md.
# The original seven-server surface lives in
# test/ruby_rails_mcp_tools_reference_system_test.rb; this file owns the
# broader companion ecosystem (rails-ai-context, coatepec, hitch-rails, etc.)
# so the original class stays within its size budget.
RSpec.describe("RubyRailsMcpCompanionEcosystemSystem") do
  let(:guide) { source("skills/agent-workflow/references/ruby-rails-mcp-tools.md") }

  def source(path)
    File.read(File.join(ROOT_DIR, path), encoding: "UTF-8")
  end

  it "security contract covers companion ecosystem categories" do
    controls = [
      "Database administration", "Browser automation",
      "Version-control writes", "Error-monitoring reads", "External context"
    ]

    controls.each { |control| expect(guide).to(include(control)) }
  end

  it "reference catalogues rails context introspection alternatives" do
    %w[rails-ai-context rails-ai-bridge active_mcp rails-ai-agents].each do |name|
      expect(guide).to(include(name))
    end
  end

  it "reference catalogues runtime interaction alternatives" do
    expect(guide).to(include("mcp_on_ruby"))
  end

  it "reference catalogues testing and verification mcps" do
    expect(guide).to(include("coatepec"))
    expect(guide).to(include("Task Completion Verifier MCP"))
    expect(guide).to(include("rails-agent-skills (Testing MCP)"))
  end

  it "reference catalogues external rails skills packs" do
    %w[37signals-skills rails-skills majestic-rails rails-cto superpowers-ruby].each do |name|
      expect(guide).to(include(name))
    end
  end

  it "reference catalogues cross stack infrastructure mcps" do
    %w[DevDb Context7].each do |name|
      expect(guide).to(include(name))
    end
    %w[Postgres MCP Pro Playwright MCP GitHub MCP
       Sentry MCP Sequential Thinking web-dev-mcp-gateway
       ruby-postgres-mcp-server].each do |name|
      expect(guide).to(include(name))
    end
  end

  it "reference catalogues custom mcp server libraries" do
    %w[fast-mcp ruby_llm-mcp mcp_rails_template].each do |name|
      expect(guide).to(include(name))
    end
    expect(guide).to(include("mcp (Official Ruby SDK)"))
  end

  it "reference catalogues authentication security libraries" do
    expect(guide).to(include("hitch-rails"))
  end

  it "reference documents recommended agent native stack" do
    layers = [
      "Routing & conventions", "Context", "Conventions", "Runtime",
      "Verification", "Production integration", "Security"
    ]

    layers.each { |layer| expect(guide).to(include("**#{layer}")) }
  end

  it "install scope table includes companion servers" do
    %w[rails-ai-context active_mcp mcp_on_ruby coatepec hitch-rails].each do |name|
      expect(guide).to(include(name))
    end
  end

  it "governance reference extends capability vocabulary" do
    governance = source("skills/agent-workflow/references/mcp-governance-and-preflight.md")

    %w[database_admin browser_automation version_control_write
       external_context_fetch].each do |capability|
      expect(governance).to(include(capability))
    end
  end

  it "governance reference documents new profiles" do
    governance = source("skills/agent-workflow/references/mcp-governance-and-preflight.md")

    %w[database_admin browser_automation version_control external_context].each do |profile|
      expect(governance).to(include("`#{profile}`"))
    end
  end

  it "permissions policy classifies companion ecosystem tools" do
    policy = source("mcp/permissions.yml")

    %w[postgres-mcp-pro devdb ruby-postgres-mcp-server playwright
       web-dev-mcp-gateway github sentry context7 sequential-thinking].each do |server|
      expect(policy).to(include(server))
    end
  end

  it "permissions policy extends isolated capabilities" do
    policy = source("mcp/permissions.yml")

    %w[database_admin_write browser_automation_write version_control_write
       external_context_fetch].each do |capability|
      expect(policy).to(include(capability))
    end
  end

  it "validator executes this system test" do
    expect(source("bin/validate"))
      .to(include("test/ruby_rails_mcp_companion_ecosystem_system_test.rb"))
  end
end
