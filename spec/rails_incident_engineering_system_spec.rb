# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsIncidentEngineeringSystem") do
  let(:required_paths) do
    %w[
      skills/rails-incident-engineering/SKILL.md
      patterns/rails/incident-triage.md
      patterns/rails/operational-runbook.md
      patterns/rails/alert-actionability.md
      patterns/rails/diagnostic-context.md
      patterns/rails/incident-timeline.md
      patterns/rails/safe-production-debugging.md
      patterns/rails/recovery-verification.md
      patterns/rails/post-incident-review.md
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true))
    end
  end

  it "manifest registers skill and patterns" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-incident-engineering")

    expect(skill.fetch("path")).to(eq("skills/rails-incident-engineering/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("production incident"))
    expect(skill.fetch("triggers")).to(include("operational runbook"))
    expect(skill.fetch("triggers")).to(include("safe production debugging"))
    expect(skill.fetch("triggers")).to(include("post-incident review"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    required_paths.drop(1).each { |relative| expect(rails_patterns).to(include(relative)) }
  end

  it "router and agent contract include incident guidance" do
    routing = File.read(File.join(ROOT_DIR, "router", "ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-incident-engineering/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails incident engineering"))
    expect(routing).to(include("rails-incident-engineering"))
    expect(change_contract).to(include("Rails incident engineering changes"))
    expect(change_contract).to(include("reversible"))
    expect(change_contract).to(include("recovery"))
  end

  it "existing observability evaluations activate incident skill" do
    %w[error-boundary.yml request-correlation.yml instrumentation-event.yml
       health-semantics.yml].each do |filename|
      evaluation = YAML.safe_load(File.read(File.join(ROOT_DIR, "evals/observability", filename),
                                            encoding: "UTF-8"))

      expect(evaluation.fetch("skills")).to(include("rails-incident-engineering"))
    end
  end

  it "skill covers incident engineering lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-incident-engineering/SKILL.md"),
                      encoding: "UTF-8")

    [
      "Incident lifecycle",
      "Triage procedure",
      "Alert actionability",
      "Diagnostic context",
      "Incident timeline",
      "Hypothesis-driven debugging",
      "Safe production debugging",
      "Mitigation and recovery",
      "Runbooks",
      "Security during incidents",
      "Post-incident review",
      "Incident-to-engineering feedback loop",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include(
                       "Do not close an incident solely because error logs stopped increasing.",
                     ))
    expect(skill).to(include("Never execute destructive SQL"))
    expect(skill).to(include("Never add credentials"))
  end
end
