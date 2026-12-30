# frozen_string_literal: true

require_relative "test_helper"

class Minitest6CompatibilityTest < Minitest::Test
  class StubTarget
    def status
      :original
    end
  end

  def setup
    super
    @lifecycle_events = [:setup]
  end

  def teardown
    if @verify_lifecycle_teardown
      @lifecycle_events << :teardown
      assert_equal([:setup, :test, :teardown], @lifecycle_events)
    end
  ensure
    super
  end

  def test_pinned_minitest_and_mock_versions_are_loaded
    assert_equal("6.1.0", Minitest::VERSION)
    assert_equal("5.27.0", Minitest::Mock::VERSION)
  end

  def test_mock_expectations_are_verified
    gateway = Minitest::Mock.new
    gateway.expect(:charge, :approved, [1_200])

    assert_equal(:approved, gateway.charge(1_200))
    assert_mock(gateway)
  end

  def test_unmet_mock_expectations_raise
    gateway = Minitest::Mock.new
    gateway.expect(:charge, :approved, [1_200])

    error = assert_raises(MockExpectationError) { gateway.verify }
    assert_match(/charge/, error.message)
  end

  def test_object_stub_is_scoped_to_its_block
    target = StubTarget.new

    target.stub(:status, :temporary) do
      assert_equal(:temporary, target.status)
    end

    assert_equal(:original, target.status)
  end

  def test_object_stub_is_restored_when_the_block_raises
    target = StubTarget.new

    assert_raises(RuntimeError) do
      target.stub(:status, :temporary) do
        assert_equal(:temporary, target.status)
        raise "force stub cleanup"
      end
    end

    assert_equal(:original, target.status)
  end

  def test_setup_and_teardown_hooks_wrap_the_test
    @verify_lifecycle_teardown = true
    @lifecycle_events << :test

    assert_equal([:setup, :test], @lifecycle_events)
  end
end
