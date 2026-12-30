require "timeout"

def wait_until(timeout: 2, interval: 0.01)
  unless timeout.is_a?(Numeric) && timeout.real? && timeout.finite? && timeout >= 0
    raise ArgumentError, "timeout must be a finite non-negative number"
  end

  unless interval.is_a?(Numeric) && interval.real? && interval.finite? && interval.positive?
    raise ArgumentError, "interval must be a finite positive number"
  end

  deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout

  loop do
    value = yield
    return value if value

    remaining = deadline - Process.clock_gettime(Process::CLOCK_MONOTONIC)
    raise Timeout::Error, "condition was not met before timeout" if remaining <= 0

    sleep([interval, remaining].min)
  end
end
