# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsActionMailerSystem") do
  let(:required_paths) do
    %w[
      skills/rails-action-mailer/SKILL.md
      patterns/rails/mailer-contract.md
      patterns/rails/mailer-delivery-semantics.md
      patterns/rails/mailer-provider-boundary.md
      patterns/rails/mailer-security-boundary.md
      patterns/rails/mailer-observability.md
      patterns/rails/mailer-testing.md
      evals/rails/action-mailer-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true))
    end
  end

  it "manifest registers skill patterns and evaluation" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"),
                                        encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-action-mailer")

    expect(skill.fetch("path")).to(eq("skills/rails-action-mailer/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("Action Mailer"))
    expect(skill.fetch("triggers")).to(include("deliver_later"))
    expect(skill.fetch("triggers")).to(include("email security"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[mailer-contract mailer-delivery-semantics mailer-provider-boundary mailer-security-boundary
       mailer-observability].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/rails/mailer-testing.md"))

    evaluation_paths = manifest.fetch("evaluations").fetch("rails-action-mailer").fetch("paths")

    expect(evaluation_paths).to(include("evals/rails/action-mailer-contract.yml"))
  end

  it "router and agent contract include mailer guidance" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-action-mailer/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Action Mailer"))
    expect(routing).to(include("rails-action-mailer"))
    expect(routing).to(include("mailer-delivery-semantics"))
    expect(change_contract).to(include("Rails Action Mailer changes"))
    expect(change_contract).to(include("deliver_now versus deliver_later"))
    expect(change_contract).to(include("provider"))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/action-mailer-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-action-mailer"))
    expect(evaluation.fetch("skills")).to(include("rails-active-job"))
    expect(evaluation.fetch("patterns")).to(include("mailer-contract"))
    expect(evaluation.fetch("patterns")).to(include("mailer-delivery-semantics"))
    expect(evaluation.fetch("patterns")).to(include("mailer-security-boundary"))
  end

  it "skill covers mailer lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-action-mailer/SKILL.md"),
                      encoding: "UTF-8")

    [
      "Mailer boundary",
      "Recipient and authorization semantics",
      "Delivery mode",
      "Transaction boundary",
      "Idempotency and duplicate delivery",
      "Message content contract",
      "Attachments",
      "Provider boundary",
      "Configuration and secrets",
      "Previews and development safety",
      "Security and privacy",
      "Observability",
      "Testing",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include(
                       "Do not use synchronous delivery from request paths merely because it is simpler.",
                     ))
    expect(skill).to(include(
                       "Do not assume a failed SMTP/API call means the provider definitely did not send.",
                     ))
    expect(skill).to(include("Never print SMTP credentials"))
  end
end
