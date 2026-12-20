# frozen_string_literal: true

require "yaml"

RSpec.describe("RailsActionMailboxSystem") do
  let(:required_paths) do
    %w[
      skills/rails-action-mailbox/SKILL.md
      patterns/rails/action-mailbox-ingress-boundary.md
      patterns/rails/action-mailbox-routing-contract.md
      patterns/rails/action-mailbox-authenticity-security.md
      patterns/rails/action-mailbox-idempotency.md
      patterns/rails/action-mailbox-processing-lifecycle.md
      patterns/rails/action-mailbox-tenant-association.md
      patterns/rails/action-mailbox-failure-quarantine.md
      patterns/rails/action-mailbox-testing.md
      evals/rails/action-mailbox-contract.yml
    ]
  end

  it "required artifacts exist" do
    required_paths.each do |relative|
      expect(File.file?(File.join(ROOT_DIR, relative))).to(be(true), "missing #{relative}")
    end
  end

  it "manifest registers skill patterns and evaluation" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"))
    skill = manifest.fetch("skills").fetch("rails-action-mailbox")

    expect(skill.fetch("path")).to(eq("skills/rails-action-mailbox/SKILL.md"))
    expect(skill.fetch("triggers")).to(include("Action Mailbox"))
    expect(skill.fetch("triggers")).to(include("InboundEmail"))
    expect(skill.fetch("triggers")).to(include("ApplicationMailbox"))
    expect(skill.fetch("triggers")).to(include("ingress"))
    expect(skill.fetch("triggers")).to(include("mailbox routing"))

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    %w[
      action-mailbox-ingress-boundary
      action-mailbox-routing-contract
      action-mailbox-authenticity-security
      action-mailbox-idempotency
      action-mailbox-processing-lifecycle
      action-mailbox-tenant-association
      action-mailbox-failure-quarantine
    ].each do |name|
      expect(rails_patterns).to(include("patterns/rails/#{name}.md"))
    end

    testing_patterns = manifest.fetch("patterns").fetch("testing").fetch("paths")

    expect(testing_patterns).to(include("patterns/rails/action-mailbox-testing.md"))

    evaluation_paths = manifest.fetch("evaluations").fetch("rails-action-mailbox").fetch("paths")

    expect(evaluation_paths).to(include("evals/rails/action-mailbox-contract.yml"))
  end

  it "router and agent contract include action mailbox" do
    routing = File.read(File.join(ROOT_DIR, "router/ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_DIR, "skills/rails-action-mailbox/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to(include("Rails Action Mailbox"))
    expect(routing).to(include("rails-action-mailbox"))
    expect(routing).to(include("action-mailbox-idempotency"))
    expect(change_contract).to(include("Rails Action Mailbox changes"))
    expect(change_contract).to(include("ingress authentication"))
    expect(change_contract).to(include("From header"))
    expect(change_contract).to(include("domain idempotency"))
  end

  it "evaluation activates expected skills and patterns" do
    evaluation = YAML.safe_load(
      File.read(File.join(ROOT_DIR, "evals/rails/action-mailbox-contract.yml"), encoding: "UTF-8"),
    )

    expect(evaluation.fetch("skills")).to(include("rails-action-mailbox"))
    expect(evaluation.fetch("skills")).to(include("rails-security"))
    expect(evaluation.fetch("skills")).to(include("rails-active-job"))
    expect(evaluation.fetch("patterns")).to(include("action-mailbox-idempotency"))
    expect(evaluation.fetch("patterns")).to(include("action-mailbox-tenant-association"))
    expect(evaluation.fetch("patterns")).to(include("action-mailbox-failure-quarantine"))
  end

  it "skill covers action mailbox lifecycle" do
    skill = File.read(File.join(ROOT_DIR, "skills/rails-action-mailbox/SKILL.md"), encoding: "UTF-8")

    [
      "Ingress boundary",
      "Mailbox routing",
      "Mailbox processing boundary",
      "Lifecycle and processing states",
      "Callbacks and failure semantics",
      "Authenticity and security",
      "Idempotency and duplicate delivery",
      "Tenant and resource association",
      "Attachments and Active Storage",
      "Transactions and asynchronous work",
      "Retention, privacy, and incineration",
      "Observability and operations",
      "Capacity and performance",
      "Local development and testing",
    ].each { |section| expect(skill).to(include(section)) }

    expect(skill).to(include("Never log full raw email bodies by default."))
    expect(skill).to(include(
                       "Do not assume one InboundEmail row means the business effect has happened exactly once.",
                     ))
    expect(skill).to(include("Treat inbound email as hostile input."))
    expect(skill).to(include(
                       "Do not trust From, Reply-To, Return-Path, or arbitrary headers as authentication",
                     ))
    expect(skill).to(include("Never claim that inbound email is exactly-once"))
  end
end
