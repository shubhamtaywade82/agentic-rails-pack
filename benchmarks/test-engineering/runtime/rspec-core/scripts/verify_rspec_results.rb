# frozen_string_literal: true

require "json"

report_path = ARGV.fetch(0) { abort "usage: verify_rspec_results.rb PATH_TO_RSPEC_JSON" }
report = JSON.parse(File.read(report_path, encoding: "UTF-8"))
summary = report.fetch("summary")
expected = {
  "example_count" => 18,
  "failure_count" => 0,
  "pending_count" => 0,
  "errors_outside_of_examples_count" => 0
}
expected.each do |key, value|
  actual = summary.fetch(key)
  abort "RSpec report #{key}: expected #{value}, got #{actual}" unless actual == value
end
examples = report.fetch("examples")
abort "RSpec report contains #{examples.length} records; expected 18" unless examples.length == 18
puts "RSpec prepared batch verified: 18 examples, 0 failures, 0 pending, 0 errors outside examples"
