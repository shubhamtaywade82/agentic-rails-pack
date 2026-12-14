require "minitest/autorun"
require_relative "/app/lib/solution"

class PowerOfTwoVerification < Minitest::Test
  def test_one
    assert PowerOfTwo.new.check?(1)
  end

  def test_two
    assert PowerOfTwo.new.check?(2)
  end

  def test_four
    assert PowerOfTwo.new.check?(4)
  end

  def test_zero
    refute PowerOfTwo.new.check?(0)
  end

  def test_negative
    refute PowerOfTwo.new.check?(-2)
  end

  def test_three
    refute PowerOfTwo.new.check?(3)
  end
end
