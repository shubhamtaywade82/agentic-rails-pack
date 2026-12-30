# frozen_string_literal: true
require "test_helper"
require "minitest/mock"
require "json"

# --- Consumer classes ---

class PriceCalculator
  def initialize(subtotal:, tax_rate:); @subtotal=subtotal; @tax_rate=tax_rate; end
  def total; (@subtotal * (1 + @tax_rate)).round; end
end

class Account
  class InsufficientFunds < StandardError; end
  attr_reader :balance
  def initialize(balance:); @balance=balance; end
  def withdraw(amount)
    raise InsufficientFunds if amount > @balance
    @balance -= amount
  end
end

class ReceiptMailer
  def deliver(receipt_id); "delivered:#{receipt_id}"; end
end
class ReceiptSender
  def initialize(mailer:); @mailer = mailer; end
  def send_receipt(id); @mailer.deliver(id); end
end

module MyGem
  class ParseError < StandardError; end
  class Parser
    def self.parse(input)
      raise ParseError, "empty field" if input.split(",").any?(&:empty?)
      input.split(",")
    end
  end
  class MemoryAdapter
    def initialize; @store = {}; end
    def write(key, value); @store[key] = value; end
    def read(key); @store[key]; end
    def close; @store.clear; end
  end
end

module DocumentAdapter
  class ParseError < StandardError; end
end
class JsonDocumentAdapter
  def parse(input)
    JSON.parse(input)
  rescue JSON::ParserError
    raise DocumentAdapter::ParseError, "invalid json"
  end
end

class ErrorBackend
  attr_reader :reported
  def initialize; @reported = []; end
  def report(exception:, handled:, severity:, context:, source:)
    @reported << { exception: exception, handled: handled }
  end
end
class ErrorSubscriber
  def initialize(reporter:); @reporter = reporter; end
  def report(exception, handled:, severity:, context:, source:)
    @reporter.report(exception: exception, handled: handled, severity: severity, context: context, source: source)
  end
end

class Price
  def initialize(string); @value = string.to_f; end
  def to_s; format("%.2f", (@value * 100).round / 100.0); end
end

module Api
  class Authentication
    Result = Struct.new(:unauthenticated?, :error_code, :error_message, keyword_init: true)
    def self.call(authorization:)
      if authorization.nil? || !authorization.start_with?("Bearer ")
        Result.new(unauthenticated?: true, error_code: :missing_credentials, error_message: "Missing or malformed bearer token")
      else
        Result.new(unauthenticated?: false, error_code: nil, error_message: nil)
      end
    end
  end
end

module Payments
  class ConfigurationError < StandardError; end
  class GatewayConfiguration
    attr_reader :endpoint, :api_key
    def initialize(endpoint:, api_key:)
      raise ConfigurationError, "missing api_key" if api_key.nil? || api_key.empty?
      @endpoint = endpoint; @api_key = api_key
    end
  end
  class CredentialResolver
    def initialize(credentials: {}); @credentials = credentials; end
    def api_key; ENV.fetch("PAYMENTS_API_KEY", @credentials[:api_key]); end
  end
  class GatewayUnavailable < StandardError; end
  class GatewayClient
    def initialize(api_key:, transport:); @api_key = api_key; @transport = transport; end
    def charge(amount)
      @transport.call(amount)
    rescue StandardError
      raise GatewayUnavailable, "payment failed"
    end
  end
end

class User; end
class FeatureFlagReader
  def self.enabled?(flag, actor:); flag == :new_checkout && actor.is_a?(User); end
end
class CheckoutFlow
  def initialize(feature_flags:); @flags = feature_flags; end
  def mode_for(user)
    FeatureFlagReader.enabled?(:new_checkout, actor: user) ? :new : :legacy
  end
end

class FastSlugNormalizer
  def self.call(input); input.strip.downcase.gsub(/\s+/, "-").gsub(/[^a-z0-9-]/, ""); end
end

# --- Tests ---

class MinitestConsumerSpecTest < Minitest::Test
  def test_price_calculator
    assert_equal 110, PriceCalculator.new(subtotal: 100, tax_rate: 0.1).total
  end

  def test_account_withdraw
    a = Account.new(balance: 100)
    a.withdraw(30)
    assert_equal 70, a.balance
  end

  def test_account_insufficient
    a = Account.new(balance: 10)
    assert_raises(Account::InsufficientFunds) { a.withdraw(30) }
  end
end

class MinitestConsumerExtraTest < Minitest::Test
  def test_receipt_sender
    mailer = Minitest::Mock.new
    mailer.expect(:deliver, nil, ["receipt-123"])
    sender = ReceiptSender.new(mailer: mailer)
    sender.send_receipt("receipt-123")
    mailer.verify
  end

  def test_mygem_parser
    assert_equal %w[alpha beta], MyGem::Parser.parse("alpha,beta")
    assert_raises(MyGem::ParseError) { MyGem::Parser.parse("alpha,,beta") }
  end

  def test_mygem_memory_adapter
    adapter = MyGem::MemoryAdapter.new
    adapter.write("k", "v")
    assert_equal "v", adapter.read("k")
    adapter.close
  end

  def test_json_document_adapter
    assert_equal({ "a" => 1 }, JsonDocumentAdapter.new.parse('{"a":1}'))
    assert_raises(DocumentAdapter::ParseError) { JsonDocumentAdapter.new.parse("{bad") }
  end

  def test_error_subscriber
    backend = ErrorBackend.new
    sub = ErrorSubscriber.new(reporter: backend)
    sub.report(StandardError.new("boom"), handled: true, severity: :error, context: { safe: true }, source: "app")
    assert_equal 1, backend.reported.size
  end

  def test_price
    assert_equal "12.35", Price.new("12.345").to_s
  end

  def test_api_authentication
    r = Api::Authentication.call(authorization: nil)
    assert r.unauthenticated?
    assert_equal :missing_credentials, r.error_code
  end

  def test_payments_gateway_configuration
    cfg = Payments::GatewayConfiguration.new(endpoint: "https://test", api_key: "test-key")
    assert_equal "https://test", cfg.endpoint
    assert_raises(Payments::ConfigurationError) { Payments::GatewayConfiguration.new(endpoint: "https://test", api_key: nil) }
  end

  def test_payments_credential_resolver
    ENV["PAYMENTS_API_KEY"] = "env-key"
    resolver = Payments::CredentialResolver.new(credentials: { api_key: "cfg-key" })
    assert_equal "env-key", resolver.api_key
  ensure
    ENV.delete("PAYMENTS_API_KEY")
  end

  def test_payments_gateway_client
    transport = ->(_a) { raise StandardError, "boom" }
    client = Payments::GatewayClient.new(api_key: "secret-canary", transport: transport)
    assert_raises(Payments::GatewayUnavailable) { client.charge(10) }
  end

  def test_checkout_flow
    flow = CheckoutFlow.new(feature_flags: {})
    assert_equal :new, flow.mode_for(User.new)
  end

  def test_fast_slug_normalizer
    assert_equal "rails-testing", FastSlugNormalizer.call("  Rails Testing  ")
  end
end
