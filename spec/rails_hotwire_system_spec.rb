# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsHotwireSystem") do
  let(:required_paths) do
    %w[
      skills/rails-hotwire/SKILL.md
      patterns/rails/turbo-drive-navigation-contract.md
      patterns/rails/turbo-frame-contract.md
      patterns/rails/turbo-stream-response-contract.md
      patterns/rails/turbo-stream-broadcast-contract.md
      patterns/rails/turbo-morph-identity.md
      patterns/rails/turbo-form-contract.md
      patterns/rails/stimulus-controller-boundary.md
      patterns/rails/stimulus-target-value-contract.md
      patterns/rails/stimulus-lifecycle-boundary.md
      patterns/rails/hotwire-progressive-enhancement.md
      patterns/rails/hotwire-csrf-security.md
      patterns/testing/hotwire-testing.md
      evals/rails/hotwire-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers hotwire" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-hotwire")

    expect(skill.fetch("path")).to(eq("skills/rails-hotwire/SKILL.md"))
    [
      "Turbo",
      "Hotwire",
      "Turbo Drive",
      "Turbo Frames",
      "Turbo Streams",
      "Stimulus",
      "morphing",
      "progressive enhancement",
      "turbo-rails",
    ].each { |trigger| expect(skill.fetch("triggers")).to(include(trigger)) }

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[
      turbo-drive-navigation-contract
      turbo-frame-contract
      turbo-stream-response-contract
      turbo-stream-broadcast-contract
      turbo-morph-identity
      turbo-form-contract
      stimulus-controller-boundary
      stimulus-target-value-contract
      stimulus-lifecycle-boundary
      hotwire-progressive-enhancement
      hotwire-csrf-security
    ].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/testing/hotwire-testing.md"))

    eval_paths = manifest.fetch("evaluations").fetch("rails-hotwire").fetch("paths")

    expect(eval_paths).to(include("evals/rails/hotwire-contract.yml"))
  end

  it "router and agent contract include hotwire" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-hotwire/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Hotwire engineering"))
    expect(routing).to(include("rails-hotwire"))
    expect(routing).to(include("turbo-frame-contract"))

    expect(change_contract).to(include("Rails Hotwire changes"))
    expect(change_contract).to(include("Turbo Frames"))
    expect(change_contract).to(include("Stimulus"))
    expect(change_contract).to(include("CSRF"))
  end

  it "evaluation activates expected contracts" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/hotwire-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-hotwire"))
    expect(evaluation.fetch("skills")).to(include("rails-authorization"))
    expect(evaluation.fetch("skills")).to(include("rails-action-cable"))
    expect(evaluation.fetch("patterns")).to(include("turbo-frame-contract"))
    expect(evaluation.fetch("patterns")).to(include("stimulus-lifecycle-boundary"))
    expect(evaluation.fetch("patterns")).to(include("hotwire-testing"))
  end

  it "skill covers hotwire boundary" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-hotwire/SKILL.md"),
                      encoding: "UTF-8")

    [
      "Turbo Drive navigation",
      "Turbo Frames",
      "Turbo Streams",
      "Turbo morphing and refresh",
      "Forms and response contracts",
      "Stimulus controller boundaries",
      "Stimulus lifecycle",
      "Security and CSRF",
      "Authentication and authorization composition",
      "Accessibility and progressive enhancement",
      "Caching and DOM identity",
      "Realtime Turbo Streams",
      "Testing strategy",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include("A Turbo Frame establishes a DOM replacement boundary."))
    expect(skill).to(include("Never treat a frame ID, DOM ID, or stream target as permission."))
    expect(skill).to(include(
                       "Do not claim Hotwire correctness merely because the page appears to work manually.",
                     ))
  end
end
