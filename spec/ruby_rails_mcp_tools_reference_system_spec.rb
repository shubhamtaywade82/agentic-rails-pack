# frozen_string_literal: true

RSpec.describe("RubyRailsMcpToolsReferenceSystem") do
  let(:guide) { source("skills/agent-workflow/references/ruby-rails-mcp-tools.md") }

  def source(path)
    File.read(File.join(ROOT_DIR, path), encoding: "UTF-8")
  end

  it "reference covers the requested external servers" do
    %w[rails-mcp-server ruby-console-mcp ask-ruby-harness-mcp ask-rails-harness-mcp
       debug-mcp ActionMCP].each do |name|
      expect(guide).to(include(name))
    end
    expect(guide).to(include("@ruby-mcp/gems-mcp"))
  end

  it "rails mcp config is documented as an executable from the same gem" do
    expect(guide).to(include(
                       "`rails-mcp-config` is an executable installed by the `rails-mcp-server` gem",
                     ))
    expect(guide).to(include("not a separate gem"))
  end

  it "action mcp is separated from local stdio servers" do
    expect(guide).to(include("does **not** implement STDIO"))
    expect(guide).to(include("Ruby 3.4.8+ or 4.0.0+ and Rails 8.1.1+"))
    expect(guide).to(include("standalone Rack"))
  end

  it "rails harness is project root and bundler scoped" do
    expect(guide).to(include("bundle exec ask-rails-harness-mcp"))
    expect(guide).to(include("working directory (`cwd`)"))
    expect(guide).to(include("`run_command` executes shell commands"))
  end

  it "generic and rails harnesses are not treated as aliases" do
    expect(guide).to(include("is the generic Ruby harness"))
    expect(guide).to(include("is the Rails-specific package"))
  end

  it "console and debugger are marked as arbitrary code execution" do
    expect(guide).to(include("arbitrary Ruby execution with persistent state"))
    expect(guide).to(include(
                       "Debugger evaluation and process control can alter live application state",
                     ))
  end

  it "security contract covers database network authorization and untrusted output" do
    controls = [
      "Least privilege", "Environment isolation", "Database controls",
      "Network controls", "Application authorization", "Untrusted tool output",
      "Credential hygiene"
    ]

    controls.each { |control| expect(guide).to(include(control)) }
  end

  it "existing pack mcp server is distinguished from application tools" do
    expect(guide).to(include("`bin/mcp-server`"))
    expect(guide).to(include("does not inspect a consuming Rails app's runtime"))
  end

  it "agent workflow and routing discover the reference" do
    expect(source("skills/agent-workflow/SKILL.md")).to(include("references/ruby-rails-mcp-tools.md"))
    expect(source("router/ROUTING.md")).to(
      include("Ruby/Rails MCP server selection, health preflight, tool permission profiles"),
    )
  end

  it "documentation entry points link the reference" do
    expect(source("README.md")).to(include("skills/agent-workflow/references/ruby-rails-mcp-tools.md"))
    expect(source("docs/CLAUDE_CODE_INTEGRATION.md")).to(
      include("../skills/agent-workflow/references/ruby-rails-mcp-tools.md"),
    )
  end

  it "validator executes this system test" do
    expect(source("bin/validate")).to(include("test/ruby_rails_mcp_tools_reference_system_test.rb"))
  end
end
