# frozen_string_literal: true
require "test_helper"

class MinitestOrderingTest < Minitest::Test
  i_suck_and_my_tests_are_order_dependent!

  def test_a
    assert true
  end

  def test_b
    assert true
  end
end
