# frozen_string_literal: true

require "uri"

class PayloadNormalizer
  def self.normalize_slug(_raw)
    raise NotImplementedError
  end

  def self.parse_webhook_url(_raw_url)
    raise NotImplementedError
  end
end
