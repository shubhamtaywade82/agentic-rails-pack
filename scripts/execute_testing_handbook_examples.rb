#!/usr/bin/env ruby
# frozen_string_literal: true

require "optparse"
require "open3"
require "rbconfig"

options = { root: File.expand_path("..", __dir__) }
OptionParser.new { |opts|
  opts.banner = "usage: ruby scripts/execute_testing_handbook_examples.rb [--root PATH]"
  opts.on("--root PATH", "Repository root containing the curated examples") do |value|
    options[:root] = File.expand_path(value)
  end
}.parse!

examples_dir = File.join(options[:root], "docs", "testing", "examples")
commands = {
  "RSpec" => [
    RbConfig.ruby, "-S", "rspec", "--format", "progress",
    File.join(options[:root], "spec", "testing_handbook_examples", "slug_normalizer_spec.rb")
  ],
  "Minitest" => [
    RbConfig.ruby, File.join(examples_dir, "minitest", "slug_normalizer_test.rb")
  ],
}

missing = [
  File.join(examples_dir, "slug_normalizer.rb"),
  File.join(examples_dir, "minitest", "slug_normalizer_test.rb"),
  File.join(options[:root], "spec", "testing_handbook_examples", "slug_normalizer_spec.rb"),
].reject { |path| File.file?(path) }
abort "Missing executable handbook example files: #{missing.join(', ')}" unless missing.empty?

def run_examples(framework, command, root)
  if framework == "Minitest" && defined?(Bundler) && Bundler.respond_to?(:with_unbundled_env)
    Bundler.with_unbundled_env { Open3.capture3(*command, chdir: root) }
  else
    Open3.capture3(*command, chdir: root)
  end
end

failed = false
commands.each do |framework, command|
  stdout, stderr, status = run_examples(framework, command, options[:root])
  $stdout.write(stdout)
  $stderr.write(stderr)
  result = status.success? ? "PASS" : "FAIL"
  puts "#{framework} executable examples: #{result}"
  failed ||= !status.success?
end

abort "Testing handbook executable examples failed." if failed

puts "Testing handbook executable examples passed."
