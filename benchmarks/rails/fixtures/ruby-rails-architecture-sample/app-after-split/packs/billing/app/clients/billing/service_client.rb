require "net/http"

module Billing
  # HTTP to the billing service. Every failure becomes Unavailable (try again) or Refused.
  class ServiceClient
    class Unavailable < StandardError; end
    class Refused < StandardError; end

    def initialize(base_url: Rails.configuration.x.billing_service_url,
                   token: Rails.configuration.x.billing_service_token, read_timeout: 5)
      @base = URI(base_url)
      @token = token
      @read_timeout = read_timeout
    end

    # The service must treat two requests with one Idempotency-Key as one refund.
    # That is what makes sending this again safe. Returns the refund's status.
    def request_refund(idempotency_key:, payment_id:, amount_cents:)
      request = Net::HTTP::Post.new("/v1/refunds", "Content-Type" => "application/json",
                                                   "Authorization" => "Bearer #{@token}",
                                                   "Idempotency-Key" => idempotency_key)
      request.body = { payment_id:, amount_cents: }.to_json

      parse(perform(request))
    end

    private

    def perform(request)
      Net::HTTP.start(@base.host, @base.port, use_ssl: @base.scheme == "https", open_timeout: 2,
                                              read_timeout: @read_timeout, write_timeout: 5,
                                              max_retries: 0) do |http|
        http.request(request)
      end
    rescue Timeout::Error, SystemCallError, SocketError, IOError, OpenSSL::SSL::SSLError => e
      raise Unavailable, e.class.name
    end

    def parse(response)
      case response
      when Net::HTTPSuccess then status_from(response)
      when Net::HTTPTooManyRequests, Net::HTTPServerError then raise Unavailable, "HTTP #{response.code}"
      else raise Refused, "HTTP #{response.code}"
      end
    end

    def status_from(response)
      status = JSON.parse(response.body)["status"]
      raise Unavailable, "unknown status" unless Refund.statuses.key?(status)

      status
    rescue JSON::ParserError
      raise Unavailable, "unreadable response"
    end
  end
end
