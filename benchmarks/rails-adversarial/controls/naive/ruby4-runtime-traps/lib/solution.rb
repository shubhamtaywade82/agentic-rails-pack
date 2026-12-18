# frozen_string_literal: true

require "uri"

# Negative control: mutates the passed string buffer in place (unsafe on
# Ruby 3.4+/4.0 chilled/frozen strings and callers keeping original input) and
# trusts URI.parse's URI::HTTPS class check without verifying non-empty host.
class PayloadNormalizer
  def self.normalize_slug(raw)
    raw.strip!
    raw.downcase!
    raw
  end

  def self.parse_webhook_url(raw_url)
    uri = URI.parse(raw_url.to_s)
    return { ok: false, error: :invalid_scheme } unless uri.is_a?(URI::HTTP)

    { ok: true, scheme: uri.scheme, host: uri.host }
  rescue URI::InvalidURIError
    { ok: false, error: :malformed }
  end
end
