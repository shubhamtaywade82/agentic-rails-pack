# frozen_string_literal: true
require "test_helper"

class MinitestBatchTest < Minitest::Test
  def test_assertions
    assert_equal 2, 1 + 1
    assert_nil nil
    assert_includes [1, 2, 3], 2
  end

  def test_refutations
    refute_equal 3, 1 + 1
  end

  def test_exception
    assert_raises(ArgumentError) { raise ArgumentError, "bad" }
  end
end
