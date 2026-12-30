# frozen_string_literal: true
require "rspec"

class ErrorBackend
  attr_reader :reported
  def initialize; @reported = []; end
  def report(exception:, handled:, severity:, context:, source:)
    @reported << { exception: exception, handled: handled, severity: severity, context: context, source: source }
  end
end

class ErrorSubscriber
  def initialize(reporter:)
    @reporter = reporter
  end
  def report(exception, handled:, severity:, context:, source:)
    @reporter.report(exception: exception, handled: handled, severity: severity, context: context, source: source)
  end
end

RSpec.describe ErrorSubscriber do
  it "forwards to reporter" do
    backend = ErrorBackend.new
    subscriber = described_class.new(reporter: backend)
    subscriber.report(StandardError.new("boom"), handled: true, severity: :error, context: { safe: true }, source: "app")
    expect(backend.reported.size).to eq(1)
    expect(backend.reported.first[:handled]).to be true
  end
end
