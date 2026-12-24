# frozen_string_literal: true

require_relative "../../docs/testing/examples/slug_availability"

RSpec.describe(TestingHandbookExamples::SlugAvailability) do
  let(:registry) { instance_double(TestingHandbookExamples::SlugRegistry) }

  it "returns available when the registry does not contain the slug" do
    allow(registry).to(receive(:exists?).with("rails-testing").and_return(false))

    result = described_class.call(" rails-testing ", registry: registry)

    expect(result).to(eq(:available))
  end

  it "returns taken when the registry already contains the slug" do
    allow(registry).to(receive(:exists?).with("rails-testing").and_return(true))

    result = described_class.call("rails-testing", registry: registry)

    expect(result).to(eq(:taken))
  end

  it "rejects a blank slug before consulting the registry" do
    expect(registry).not_to(receive(:exists?))

    expect do
      described_class.call("  ", registry: registry)
    end.to(raise_error(ArgumentError, "slug must be present"))
  end
end
