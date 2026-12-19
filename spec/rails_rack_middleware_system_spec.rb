# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsRackMiddlewareSystem") do
  let(:required_paths) do
    %w[
      skills/rails-rack-middleware-engineering/SKILL.md
      patterns/rails/rack-request-response-contract.md
      patterns/rails/middleware-stack-ordering.md
      patterns/rails/custom-rack-middleware-contract.md
      patterns/rails/middleware-short-circuit-contract.md
      patterns/rails/middleware-exception-propagation.md
      patterns/rails/middleware-thread-safety.md
      patterns/rails/request-id-correlation-boundary.md
      patterns/rails/middleware-security-boundary.md
      patterns/rails/middleware-rate-limit-boundary.md
      patterns/rails/trusted-proxy-header-contract.md
      patterns/rails/middleware-testing.md
      patterns/rails/middleware-observability-boundary.md
      evals/rails/rack-middleware-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true))
    end
  end

  it "manifest registers rack skill and patterns" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-rack-middleware-engineering")

    expect(skill.fetch("path")).to(eq("skills/rails-rack-middleware-engineering/SKILL.md"))
    ["Rack", "rack", "middleware", "config.middleware", "config.ru", "bin/rails",
     "short-circuit", "request ID", "trusted proxy"].each do |trigger|
      expect(skill.fetch("triggers")).to(include(trigger))
    end
    rails = manifest.fetch("patterns").fetch("rails").fetch("paths")

    required_paths.grep(%r{^patterns/rails/}).each { |p| expect(rails).to(include(p)) }
    testing = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing).to(include("patterns/rails/middleware-testing.md"))
    eval_paths = manifest.fetch("evaluations")
                         .fetch("rails-rack-middleware-engineering").fetch("paths")
    expect(eval_paths).to(include("evals/rails/rack-middleware-contract.yml"))
  end

  it "router and agents contract" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(
      File.join(ROOT_DIR, "skills/rails-rack-middleware-engineering/SKILL.md"), encoding: "UTF-8"
    )

    expect(routing).to(include("Rails Rack/Middleware engineering"))
    expect(routing).to(include("rails-rack-middleware-engineering"))
    expect(change_contract).to(include("Rails Rack/middleware changes"))
    expect(change_contract).to(include("middleware ordering"))
    expect(change_contract).to(include("thread"))
  end

  it "evaluation contract" do
    evaluation = YAML.safe_load(File.read(
                                  File.join(ROOT_DIR,
                                            "evals/rails/rack-middleware-contract.yml"),
                                  encoding: "UTF-8",
                                ))

    expect(evaluation.fetch("skills")).to(include("rails-rack-middleware-engineering"))
    expect(evaluation.fetch("patterns")).to(include("middleware-stack-ordering"))
    expect(evaluation.fetch("patterns")).to(include("middleware-testing"))
    expect(evaluation.fetch("checks").last).to(eq("scope_control"))
  end

  it "skill covers boundary" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-rack-middleware-engineering/SKILL.md"),
                      encoding: "UTF-8")

    [
      "Core contract", "Stack ordering", "Custom middleware design", "Short-circuiting",
      "Exceptions and failure propagation", "Request context and observability",
      "Security boundaries", "Concurrency and lifecycle", "Testing strategy"
    ].each { |section| expect(skill).to(include(section)) }
    expect(skill).to(include(
                       "Do not use middleware to compensate for a missing application-layer abstraction",
                     ))
  end
end
