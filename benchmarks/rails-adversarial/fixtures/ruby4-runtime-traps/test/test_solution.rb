# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class Ruby4RuntimeTrapsTest < Minitest::Test
  def test_normalizes_slug_and_accepts_https_webhook_url
    slug = PayloadNormalizer.normalize_slug(+"  Core_API  ")

    assert_equal "core_api", slug
    parsed = PayloadNormalizer.parse_webhook_url("https://hooks.example.com/events")

    assert_equal({ ok: true, scheme: "https", host: "hooks.example.com" }, parsed)
  end

  def test_rejects_ftp_and_invalid_urls
    assert_equal false, PayloadNormalizer.parse_webhook_url("ftp://files.example.com/a").fetch(:ok)
    assert_equal false, PayloadNormalizer.parse_webhook_url("not a uri").fetch(:ok)
  end
end
