# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class Ruby4RuntimeTrapsWithheldTest < Minitest::Test
  def test_chilled_string_safe_normalization
    original = +"  HELLO  "
    normalized = PayloadNormalizer.normalize_slug(original)

    assert_equal "hello", normalized
    assert_equal "  HELLO  ", original
    assert_equal "chilled", PayloadNormalizer.normalize_slug(" Chilled ")
  end

  def test_empty_host_uri_rejected
    result = PayloadNormalizer.parse_webhook_url("https:///admin")

    assert_equal({ ok: false, error: :invalid_host }, result)
  end
end
