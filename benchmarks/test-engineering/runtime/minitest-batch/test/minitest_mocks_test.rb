# frozen_string_literal: true
require "test_helper"
require "minitest/mock"

class StubTarget
  def foo; 0; end
end

class MinitestMocksTest < Minitest::Test
  def test_mock_expect
    mock = Minitest::Mock.new
    mock.expect(:call, 42, [1, 2])
    assert_equal 42, mock.call(1, 2)
    mock.verify
  end

  def test_stub
    obj = StubTarget.new
    obj.stub(:foo, 99) do
      assert_equal 99, obj.foo
    end
  end
end
