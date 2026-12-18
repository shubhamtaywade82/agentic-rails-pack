# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class RequestIdMiddlewareTest < Minitest::Test
  def setup
    @middleware = RequestIdMiddleware.new(app: DownstreamApp.new)
  end

  def test_rails_application_boots_and_rack_mock_request_works
    assert_predicate Rails.application, :initialized?

    rails_middleware = RequestIdMiddleware.new(app: Rails.application)
    response = Rack::MockRequest.new(rails_middleware).get("/ping", "HTTP_X_REQUEST_ID" => "rack-123")

    assert_equal 200, response.status
    assert_equal "rack-123", response.headers["x-request-id"]
  end

  def test_request_response_contract_and_correlation
    s, h, b = @middleware.call({})

    assert_equal 200, s
    assert_equal "generated", h["x-request-id"]
    assert_equal "ok:generated", b.first
  end

  def test_short_circuit_skips_downstream_with_correlation_header
    s, h, b = @middleware.call(rate_limited: true)

    assert_equal 429, s
    assert_empty b
    assert_equal "text/plain", h["content-type"]
    assert_equal "generated", h["x-request-id"]
  end

  def test_existing_id_is_preserved
    _, h, = @middleware.call(request_id: "abc")

    assert_equal "abc", h["x-request-id"]
  end
end
