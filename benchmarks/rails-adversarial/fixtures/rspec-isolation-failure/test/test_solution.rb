# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/solution"

class RspecIsolationFailureTest < Minitest::Test
  def test_scopes_locale_to_block_and_returns_block_value
    result = CurrentLocale.with(:fr) do
      assert_equal :fr, CurrentLocale.current
      :done
    end

    assert_equal :done, result
    assert_equal :en, CurrentLocale.current
  end

  def test_nested_overrides_restore_the_outer_locale
    CurrentLocale.with(:fr) do
      assert_equal :fr, CurrentLocale.current
      CurrentLocale.with(:de) do
        assert_equal :de, CurrentLocale.current
      end
      assert_equal :fr, CurrentLocale.current
    end
    assert_equal :en, CurrentLocale.current
  end
end
