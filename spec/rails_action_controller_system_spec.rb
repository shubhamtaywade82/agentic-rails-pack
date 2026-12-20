# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsActionControllerSystem") do
  describe "RailsActionControllerSystemTest" do
    let(:required_paths) do
      %w[
        skills/rails-action-controller/SKILL.md
        patterns/rails/action-controller-request-boundary.md
        patterns/rails/strong-parameters-contract.md
        patterns/rails/controller-response-contract.md
        patterns/rails/controller-session-cookie-boundary.md
        patterns/rails/action-controller-callback-contract.md
        patterns/rails/controller-content-negotiation.md
        patterns/rails/conditional-response-cache.md
        patterns/rails/controller-streaming-download.md
        patterns/rails/controller-exception-boundary.md
        patterns/rails/action-controller-testing.md
        evals/rails/action-controller-contract.yml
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
      skill = manifest.fetch("skills").fetch("rails-action-controller")

      expect(skill.fetch("path")).to(eq("skills/rails-action-controller/SKILL.md"))
      expect(skill.fetch("triggers")).to(include("Action Controller"))
      expect(skill.fetch("triggers")).to(include("strong parameters"))
      expect(skill.fetch("triggers")).to(include("content negotiation"))
      expect(skill.fetch("triggers")).to(include("rescue_from"))
      expect(skill.fetch("triggers")).to(include("ETag"))
      expect(skill.fetch("triggers")).to(include("streaming"))

      rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

      %w[
        action-controller-request-boundary
        strong-parameters-contract
        controller-response-contract
        controller-session-cookie-boundary
        action-controller-callback-contract
        controller-content-negotiation
        conditional-response-cache
        controller-streaming-download
        controller-exception-boundary
      ].each do |name|
        expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
      end

      testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

      expect(testing_patterns).to(include("patterns/rails/action-controller-testing.md"))

      evaluation_paths = manifest.fetch("evaluations").fetch("rails-action-controller").fetch("paths")

      expect(evaluation_paths).to(include("evals/rails/action-controller-contract.yml"))
    end

    it "router and agent contract include action controller" do
      routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
      change_contract = File.read(File.join(ROOT_DIR, "skills/rails-action-controller/SKILL.md"),
                                  encoding: "UTF-8")

      expect(routing).to(include("Rails Action Controller"))
      expect(routing).to(include("rails-action-controller"))
      expect(routing).to(include("strong-parameters-contract"))
      expect(change_contract).to(include("Rails Action Controller changes"))
      expect(change_contract).to(include("params.expect"))
      expect(change_contract).to(include("controller callback"))
      expect(change_contract).to(include("conditional response"))
      expect(change_contract).to(include("streaming"))
      expect(change_contract).to(include("rescue_from"))
      expect(change_contract).to(include("resource-loading placement"))
      expect(change_contract).to(include("memoized reader"))
      expect(change_contract).to(include("never claim memoization is faster"))
    end

    it "evaluation activates expected skills and patterns" do
      evaluation = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "evals/rails/action-controller-contract.yml"), encoding: "UTF-8"),
      )

      expect(evaluation.fetch("skills")).to(include("rails-action-controller"))
      expect(evaluation.fetch("skills")).to(include("rails-security"))
      expect(evaluation.fetch("patterns")).to(include("strong-parameters-contract"))
      expect(evaluation.fetch("patterns")).to(include("conditional-response-cache"))
      expect(evaluation.fetch("patterns")).to(include("controller-streaming-download"))
      expect(evaluation.fetch("patterns")).to(include("action-controller-testing"))

      evaluation_case_names = evaluation.fetch("cases").map { |case_data| case_data.fetch("name") }

      expect(evaluation_case_names).to(include("resource-loading-placement"))

      expect(evaluation_case_names).to(include("memoization-performance-claim"))
    end
  end

  describe "RailsActionControllerLifecycleSystemTest" do
    it "skill covers action controller lifecycle" do
      skill = File.read(File.join(ROOT_DIR, "skills/rails-action-controller/SKILL.md"),
                        encoding: "UTF-8")

      [
        "Request boundary",
        "Parameters and strong parameters",
        "Request object semantics",
        "Response contract",
        "Render and redirect semantics",
        "Sessions, cookies, and flash",
        "Controller callbacks",
        "Content negotiation",
        "Conditional GET and HTTP cache validators",
        "Streaming and downloads",
        "Exception handling",
        "Security and privacy",
        "Performance and capacity",
        "Testing",
      ].each { |section| expect(skill).to(include(section)) }

      expect(skill).to(include("Do not use permit! merely to make an integration work"))
      expect(skill).to(include("Do not stream an unbounded database query"))
      expect(skill).to(include("Do not catch StandardError broadly"))
      expect(skill).to(include("Do not enable cross-host redirects for untrusted input"))
      expect(skill).to(include("validation success as authorization"))
      expect(skill).to(include("Resource loading is a boundary-placement decision"))
      expect(skill).to(include("Do not treat `||=` memoization as inherently faster"))
    end
  end

  describe "RailsActionControllerRails8ContractTest" do
    it "rails8 action pack defaults and fallbacks" do
      skill = File.read(File.join(ROOT_DIR, "skills/rails-action-controller/SKILL.md"),
                        encoding: "UTF-8")
      tokens = ["params.expect", "allow_browser", "rate_limit", "Sec-Fetch", "Rails.event",
                "Rails 7.1"]
      missing = tokens.reject { |tok| skill.include?(tok) }

      expect(missing).to(be_empty, "missing tokens: #{missing.join(', ')}")
    end
  end
end
