# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsActionCableSystem") do
  let(:required_paths) do
    %w[
      skills/rails-action-cable/SKILL.md
      patterns/rails/action-cable-connection-auth.md
      patterns/rails/action-cable-channel-authorization.md
      patterns/rails/action-cable-stream-contract.md
      patterns/rails/action-cable-broadcast-contract.md
      patterns/rails/action-cable-reconciliation.md
      patterns/rails/action-cable-capacity.md
      patterns/rails/action-cable-failure-boundary.md
      patterns/rails/action-cable-testing.md
      evals/rails/action-cable-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill patterns and evaluation" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-action-cable")

    expect(skill.fetch("path")).to(eq("skills/rails-action-cable/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("Action Cable"))
    expect(skill.fetch("triggers")).to(include("WebSocket"))
    expect(skill.fetch("triggers")).to(include("channel authorization"))
    expect(skill.fetch("triggers")).to(include("reconnect"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[
      action-cable-connection-auth action-cable-channel-authorization action-cable-stream-contract
      action-cable-broadcast-contract action-cable-reconciliation action-cable-capacity
      action-cable-failure-boundary
    ].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/rails/action-cable-testing.md"))

    evaluation_paths = manifest.fetch("evaluations").fetch("rails-action-cable").fetch("paths")

    expect(evaluation_paths).to(include("evals/rails/action-cable-contract.yml"))
  end

  it "router and agent contract include action cable" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-action-cable/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Action Cable"))
    expect(routing).to(include("rails-action-cable"))
    expect(routing).to(include("action-cable-reconciliation"))
    expect(change_contract).to(include("Rails Action Cable changes"))
    expect(change_contract).to(include(
                                 "authentication separate from per-channel/resource authorization",
                               ))
    expect(change_contract).to(include("Action Cable as durable messaging"))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/action-cable-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-action-cable"))
    expect(evaluation.fetch("skills")).to(include("rails-security"))
    expect(evaluation.fetch("patterns")).to(include("action-cable-channel-authorization"))
    expect(evaluation.fetch("patterns")).to(include("action-cable-broadcast-contract"))
    expect(evaluation.fetch("patterns")).to(include("action-cable-reconciliation"))
  end

  it "skill covers action cable lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-action-cable/SKILL.md"),
                      encoding: "UTF-8")

    [
      "Connection authentication",
      "Connection lifecycle",
      "Channel boundary",
      "Subscription authorization",
      "Channel parameters",
      "Stream naming",
      "Broadcast contract",
      "Realtime is not durable delivery",
      "Client reconnect and resubscribe",
      "Client actions",
      "Broadcasting after state changes",
      "Broadcast fan-out",
      "Backpressure and overload",
      "Realtime capacity model",
      "Redis and adapter topology",
      "Failure behavior",
      "Security and privacy",
      "Operational lifecycle",
      "Observability",
      "Testing",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include("Authentication proves identity; it does not grant subscription access."))
    expect(skill).to(include("Do not use Action Cable as a durable queue."))
    expect(skill).to(include(
                       "Never let a client select a broadcast namespace that it could not otherwise authorize.",
                     ))
    expect(skill).to(include(
                       "Do not claim a single broadcast after reconnect repairs all missed state.",
                     ))
  end
end
