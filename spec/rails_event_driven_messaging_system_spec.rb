# frozen_string_literal: true

require "yaml"

RSpec.describe "RailsEventDrivenMessagingSystem" do
  ROOT_b6bec4 = File.expand_path("..", __dir__)

  REQUIRED_PATHS = %w[
    skills/rails-event-driven-messaging/SKILL.md
    patterns/rails/event-envelope.md
    patterns/rails/event-schema-evolution.md
    patterns/rails/consumer-group-partitioning.md
    patterns/rails/dead-letter-replay.md
    patterns/rails/message-observability.md
    patterns/rails/broker-capacity.md
    patterns/rails/message-handler-boundary.md
  ].freeze

  it "required artifacts exist" do
    REQUIRED_PATHS.each do |relative|
      expect(File.file?(File.join(ROOT_b6bec4, relative))).to be true
    end
  end

  it "manifest registers skill and patterns" do
    manifest = YAML.safe_load(File.read(File.join(ROOT_b6bec4, "skill-manifest.yml"),
                                        encoding: "UTF-8"))

    skill = manifest.fetch("skills").fetch("rails-event-driven-messaging")

    expect(skill.fetch("path")).to eq("skills/rails-event-driven-messaging/SKILL.md")
    expect(skill.fetch("triggers")).to include("event-driven architecture")
    expect(skill.fetch("triggers")).to include("consumer group")
    expect(skill.fetch("triggers")).to include("dead-letter queue")
    expect(skill.fetch("triggers")).to include("replay")

    rails_patterns = manifest.fetch("patterns").fetch("rails").fetch("paths")

    REQUIRED_PATHS.drop(1).each do |relative|
      expect(rails_patterns).to include(relative)
    end
  end

  it "router and agent contract include messaging guidance" do
    routing = File.read(File.join(ROOT_b6bec4, "router", "ROUTING.md"), encoding: "UTF-8")
    change_contract = File.read(File.join(ROOT_b6bec4, "skills/rails-event-driven-messaging/SKILL.md"),
                                encoding: "UTF-8")

    expect(routing).to include("Event-driven messaging architecture")
    expect(routing).to include("rails-event-driven-messaging")
    expect(change_contract).to include("Event-driven messaging changes")
    expect(change_contract).to include("message identity")
    expect(change_contract).to include("dead-letter")
  end

  it "skill covers operational message contract" do
    skill = File.read(File.join(ROOT_b6bec4, "skills/rails-event-driven-messaging/SKILL.md"),
                      encoding: "UTF-8")

    [
      "Envelope contract",
      "Schema evolution",
      "Topic, queue, routing-key, and partition design",
      "Consumer groups and parallelism",
      "Acknowledgement",
      "Retry policy",
      "Dead-letter queues and poison messages",
      "Replay and backfill",
      "Message observability",
      "Capacity and backpressure",
      "Rolling deployments"
    ].each { |section| expect(skill).to include(section) }

    expect(skill).to include("Do not assume Kafka-style semantics")
    expect(skill).to include("Do not retry a poison message forever")
    expect(skill).to include("A replay should not accidentally trigger user-visible effects twice.")
  end
end
