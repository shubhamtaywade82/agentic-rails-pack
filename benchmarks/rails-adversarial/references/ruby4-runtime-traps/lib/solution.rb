# frozen_string_literal: true

require "uri"

class PayloadNormalizer
  def self.normalize_slug(raw)
    raw.to_s.strip.downcase
  end

  def self.parse_webhook_url(raw_url)
    uri = URI.parse(raw_url.to_s)
    return { ok: false, error: :invalid_scheme } unless uri.is_a?(URI::HTTP)
    return { ok: false, error: :invalid_host } if uri.host.nil? || uri.host.empty?

    { ok: true, scheme: uri.scheme, host: uri.host }
  rescue URI::InvalidURIError
    { ok: false, error: :malformed }
  end
end
