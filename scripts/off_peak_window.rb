#!/usr/bin/env ruby
# frozen_string_literal: true

# Determines whether the current UTC time falls in the off-peak pricing
# window used by the Ollama Cloud model pricing:
#   - Weekdays: outside 12:00-18:00 UTC (i.e. before 12:00 or after 18:00)
#   - Weekends: all day
#
# Off-peak windows carry discounted rates for models that publish an
# "(Off-Peak)" tier (e.g. deepseek-v4.1-flash, deepseek-v4-pro). Use this
# helper to gate or schedule expensive AI workloads so they run when the
# discount applies.
#
# Usage:
#   ruby scripts/off_peak_window.rb            # prints "off-peak" or "peak"
#   ruby scripts/off_peak_window.rb --json     # prints {"off_peak":true,...}
#   ruby scripts/off_peak_window.rb --exit     # exit 0 if off-peak, 1 if peak
require "json"
require "time"

now = Time.now.utc
weekday = now.wday.between?(1, 5) # Mon-Fri
off_peak =
  if weekday
    hour = now.hour + (now.min / 60.0)
    hour < 12.0 || hour >= 18.0
  else
    true
  end

payload = {
  "off_peak" => off_peak,
  "utc" => now.iso8601,
  "weekday" => weekday,
  "window" => off_peak ? "off-peak (discounted rates apply)" : "peak (standard rates)",
}

if ARGV.include?("--json")
  puts JSON.generate(payload)
elsif ARGV.include?("--exit")
  exit(off_peak ? 0 : 1)
else
  puts off_peak ? "off-peak" : "peak"
end
