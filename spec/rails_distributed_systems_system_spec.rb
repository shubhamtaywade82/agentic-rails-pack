# frozen_string_literal: true

require "yaml"

RSpec.describe "RailsDistributedSystemsSystem" do
  ROOT_ad045b = File.expand_path("..", __dir__)

  REQUIRED_PATHS = %w[
    skills/rails-distributed-systems/SKILL.md
    patterns/rails/distributed-service-boundary.md
    patterns/rails/message-delivery-contract.md
    patterns/rails/outbox-publication.md
    patterns/rails/inbox-deduplication.md
    patterns/rails/saga-orchestration.md
    patterns/rails/distributed-lock.md
    patterns/rails/eventual-consistency.md
  ].freeze

  it "required artifacts exist" do
    REQUIRED_PATHS.each do |relative|
      expect(File.file?(File.join(ROOT_ad045b, relative))).to be true
    end
  end

  it "manifest registers distributed skill and patterns" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_ad045b, "skill-manifest.yml"),
                                        encoding: "UTF-8"))

    skill = manifest.fetch("skills").fetch("rails-distributed-systems")

    expect(skill.fetch("path")).to eq("skills/rails-distributed-systems/SKILL.md")
    expect(skill.fetch("triggers")).to include("outbox")
    expect(skill.fetch("triggers")).to include("inbox")
    expect(skill.fetch("triggers")).to include("saga")
    expect(skill.fetch("triggers")).to include("distributed lock")

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    REQUIRED_PATHS.drop(1).each do |relative|
      expect(rails_patterns).to include(relative)
    end
  end

  it "router and agent contract include distributed guidance" do
    routing = File.read(File.join(ROOT_ad045b, "router", "ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_ad045b, "skills/rails-distributed-systems/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to include("rails-distributed-systems")
    expect(routing).to include("Distributed systems and service architecture")
    expect(change_contract).to include("Distributed systems and service architecture changes")
    expect(change_contract).to include("never assume exactly-once execution")
    expect(change_contract).to include("distributed locks")
  end

  it "skill covers failure and recovery contracts" do
    skill = File.read(File.join(ROOT_ad045b, "skills/rails-distributed-systems/SKILL.md"),
                      encoding: "UTF-8")

    %w[
      Delivery semantics
      Outbox
      Inbox and deduplication
      Consistency
      Sagas
      Distributed locks
      Ordering and replay
      Failure model
      Rollout compatibility
      Testing
    ].each do |heading|
      expect(skill).to include(heading.split.map { |word| word }.join(" "))
    end

    expect(skill).to include("Do not assume exactly-once execution.")
    expect(skill).to include("producer commit before publish")
    expect(skill).to include("consumer crash after side effect")
  end
end
