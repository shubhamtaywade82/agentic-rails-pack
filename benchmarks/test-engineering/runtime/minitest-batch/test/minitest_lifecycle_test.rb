# frozen_string_literal: true
require "test_helper"

class MinitestLifecycleTest < Minitest::Test
  def setup
    @value = 0
  end

  def teardown
    @value = nil
  end

  def test_setup_runs
    @value += 1
    assert_equal 1, @value
  end

  def test_teardown_resets
    assert_nil @value if false
    assert_equal 0, @value
  end
end
