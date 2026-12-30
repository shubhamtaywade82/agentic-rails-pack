require "minitest/autorun"
require "timeout"

require_relative "wait_until_helper"

class WaitUntilProbeTest < Minitest::Test
  def test_returns_value_immediately_when_condition_is_already_true
    calls = 0
    result = wait_until(timeout: 0.5, interval: 0.05) do
      calls += 1
      :ready
    end

    assert_equal :ready, result
    assert_equal 1, calls
  end

  def test_polls_until_a_worker_makes_condition_true
    state = nil
    worker = Thread.new do
      sleep 0.03
      state = :completed
    end

    assert_equal :completed, wait_until(timeout: 0.5, interval: 0.005) { state }
    worker.value
  ensure
    worker&.kill
    worker&.join
  end

  def test_raises_timeout_error_with_a_monotonic_deadline
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)

    error = assert_raises(Timeout::Error) do
      wait_until(timeout: 0.04, interval: 0.01) { false }
    end

    elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
    assert_match(/condition was not met/, error.message)
    assert_operator elapsed, :>=, 0.035
    assert_operator elapsed, :<, 1.0
  end

  def test_rejects_invalid_timeout_and_interval_values
    assert_raises(ArgumentError) { wait_until(timeout: -1) { false } }
    assert_raises(ArgumentError) { wait_until(timeout: Float::INFINITY) { false } }
    assert_raises(ArgumentError) { wait_until(interval: 0) { false } }
    assert_raises(ArgumentError) { wait_until(interval: Float::NAN) { false } }
  end
end
