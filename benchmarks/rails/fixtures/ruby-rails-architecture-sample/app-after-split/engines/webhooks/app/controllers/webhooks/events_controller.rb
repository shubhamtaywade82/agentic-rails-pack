module Webhooks
  class EventsController < ApplicationController
    MAX_BYTES = 64.kilobytes

    def create
      provider = request.path_parameters[:provider]
      secret = Webhooks.secrets[provider]
      return head :not_found if secret.blank?

      body = request.raw_post
      return head :content_too_large if body.bytesize > MAX_BYTES
      return head :unauthorized unless signed?(body, secret)

      payload = JSON.parse(body)
      external_id = payload["id"] if payload.is_a?(Hash)
      return head :bad_request unless external_id.is_a?(String) && external_id.present?

      Event.receive!(provider:, external_id:, payload:)
      head :ok
    end

    private

    # Check your provider's documentation: header names and signed content differ.
    def signed?(body, secret)
      expected = OpenSSL::HMAC.hexdigest("SHA256", secret, body)

      ActiveSupport::SecurityUtils.secure_compare(expected, request.headers["X-Webhook-Signature"].to_s)
    end
  end
end
