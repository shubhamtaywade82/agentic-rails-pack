# frozen_string_literal: true

require "fileutils"
require "rspec/core"

FileUtils.mkdir_p("tmp")

arguments = [
  "--format", "progress",
  "--format", "json", "--out", "tmp/rspec-core-results.json",
  "--require", "./spec/support/fence_010_matcher.rb",
  "--require", "./spec/support/fence_156.rb",
  "spec/fence_006_change_matcher_spec.rb",
  "spec/fence_007_exception_matcher_spec.rb",
  "spec/fence_008_numeric_matchers_spec.rb",
  "spec/fence_009_composed_matcher_spec.rb",
  "spec/fence_010_matcher_spec.rb",
  "spec/fence_012_mocks_spec.rb",
  "spec/fence_077_spec.rb",
  "spec/fence_083_spec.rb",
  "spec/fence_089_property_spec.rb",
  "spec/fence_093_wait_until_spec.rb",
  "spec/fence_150_rake_spec.rb",
  "spec/fence_172_discount_spec.rb",
  "spec/fence_157_spec.rb"
]

# Passing an explicit argument array avoids exposing RSpec formatter options
# to process ARGV. Fence 150 initializes Rake in the same Ruby process.
exit RSpec::Core::Runner.run(arguments, $stderr, $stdout)
