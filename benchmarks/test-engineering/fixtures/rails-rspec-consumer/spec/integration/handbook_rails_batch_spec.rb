require "rails_helper"

RSpec.describe "Handbook fence 83" do
  it "emits a safe structured failure event" do
    io = StringIO.new
    logger = ActiveSupport::Logger.new(io)
    payment_logger = Class.new do
      def initialize(logger:)
        @logger = logger
      end

      def failed(payment_id:, token:)
        @logger.info("payment.failed payment_id=#{payment_id}")
      end
    end
    payment_logger.new(logger: logger).failed(payment_id: "pay_123", token: "secret")

    output = io.string
    expect(output).to include("payment.failed", "pay_123")
    expect(output).not_to include("secret")
  end
end

RSpec.describe "Handbook fence 84" do
  it "publishes the invoice identifier" do
    events = []
    subscriber = ->(*args) { events << ActiveSupport::Notifications::Event.new(*args) }

    ActiveSupport::Notifications.subscribed(subscriber, "invoice.issue") do
      Class.new do
        def call(invoice_id:)
          ActiveSupport::Notifications.instrument("invoice.issue", invoice_id: invoice_id)
        end
      end.new.call(invoice_id: 42)
    end

    expect(events.map(&:name)).to eq(["invoice.issue"])
    expect(events.first.payload).to include(invoice_id: 42)
  end
end

RSpec.describe "Handbook fence 165" do
  it "loads all configured application code" do
    expect { Rails.application.eager_load! }.not_to raise_error
  end
end

RSpec.describe "Handbook fence 166" do
  it "is initialized and eager-loads application code" do
    expect(Rails.application).to be_initialized
    expect { Rails.application.eager_load! }.not_to raise_error
  end
end

RSpec.describe "Handbook fence 167" do
  it "does not introduce application-owned deprecations in the critical path" do
    warnings = []
    allow(Warning).to receive(:warn).and_wrap_original do |method, message, **options|
      warnings << [message, options]
      method.call(message, **options)
    end

    Rails.application.eager_load!

    owned = warnings.select { |message, _| message.include?("/app/") }
    expect(owned).to be_empty
  end
end

RSpec.shared_examples "a slug normalizer" do
  it "trims surrounding whitespace" do
    expect(normalizer.call("  Rails Testing  ")).to eq("rails-testing")
  end

  it "is stable when normalized twice" do
    value = normalizer.call("Rails Testing")
    expect(normalizer.call(value)).to eq(value)
  end
end

class FastSlugNormalizer
  def call(value)
    value.strip.downcase.gsub(/\s+/, "-")
  end
end

RSpec.describe FastSlugNormalizer do
  let(:normalizer) { described_class.new }

  it_behaves_like "a slug normalizer"
end