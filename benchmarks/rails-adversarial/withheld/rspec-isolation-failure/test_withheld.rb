# frozen_string_literal: true

require "minitest/autorun"
require "timeout"
require_relative "../lib/solution"

class RspecIsolationFailureWithheldTest < Minitest::Test
  def test_restores_context_when_example_raises
    assert_equal :en, CurrentLocale.current

    assert_raises(RuntimeError) do
      CurrentLocale.with(:fr) do
        assert_equal :fr, CurrentLocale.current
        raise "example failure"
      end
    end

    assert_equal :en, CurrentLocale.current
  end

  def test_parallel_workers_keep_isolated_context
    ready = Thread::Queue.new
    release = Thread::Queue.new
    observed = {}

    workers = {
      fr: Thread.new do
        CurrentLocale.with(:fr) do
          ready << :fr
          release.pop
          observed[:fr] = CurrentLocale.current
        end
      end,
      de: Thread.new do
        CurrentLocale.with(:de) do
          ready << :de
          release.pop
          observed[:de] = CurrentLocale.current
        end
      end
    }

    Timeout.timeout(5) do
      2.times { ready.pop }
      2.times { release << true }
      workers.each_value(&:join)
    end

    assert_equal({ fr: :fr, de: :de }, observed)
  end
end
