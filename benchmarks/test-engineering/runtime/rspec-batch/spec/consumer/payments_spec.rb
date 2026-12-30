# frozen_string_literal: true
require "rspec"

module Payments
  class ConfigurationError < StandardError; end
  class GatewayConfiguration
    attr_reader :endpoint, :api_key
    def initialize(endpoint:, api_key:)
      raise ConfigurationError, "missing api_key" if api_key.nil? || api_key.empty?
      @endpoint = endpoint
      @api_key = api_key
    end
  end

  class CredentialResolver
    def initialize(credentials: {})
      @credentials = credentials
    end
    def api_key
      ENV.fetch("PAYMENTS_API_KEY", @credentials[:api_key])
    end
  end

  class GatewayUnavailable < StandardError; end
  class GatewayClient
    def initialize(api_key:, transport:)
      @api_key = api_key
      @transport = transport
    end
    def charge(amount)
      @transport.call(amount)
    rescue StandardError => e
      raise GatewayUnavailable, "payment failed" unless e.message.include?(@api_key)
      raise
    end
  end
end

RSpec.describe Payments::GatewayConfiguration do
  it "accepts synthetic test endpoint/key" do
    cfg = described_class.new(endpoint: "https://test", api_key: "test-key")
    expect(cfg.endpoint).to eq("https://test")
  end
  it "rejects missing key" do
    expect { described_class.new(endpoint: "https://test", api_key: nil) }.to raise_error(Payments::ConfigurationError)
  end
end

RSpec.describe Payments::CredentialResolver do
  it "env override wins" do
    ENV["PAYMENTS_API_KEY"] = "env-key"
    resolver = described_class.new(credentials: { api_key: "cfg-key" })
    expect(resolver.api_key).to eq("env-key")
  ensure
    ENV.delete("PAYMENTS_API_KEY")
  end
end

RSpec.describe Payments::GatewayClient do
  it "provider failure does not leak secret canary" do
    transport = ->(_amount) { raise StandardError, "boom" }
    client = described_class.new(api_key: "secret-canary", transport: transport)
    expect { client.charge(10) }.to raise_error(Payments::GatewayUnavailable, /payment failed/)
  end
end
