#!/usr/bin/env ruby
# frozen_string_literal: true

require "json"
require "optparse"
require_relative "../lib/ruby_agent_skills/upstream_drift_watch"

ROOT = File.expand_path("..", __dir__)
options = { registry: File.join(ROOT, "framework-drift.yml") }

OptionParser.new do |opts|
  opts.banner = "usage: ruby scripts/check_upstream_framework_drift.rb [options]"
  opts.on("--registry PATH") { |v| options[:registry] = File.expand_path(v) }
  opts.on("--ruby-json PATH") { |v| options[:ruby_json] = File.read(v, encoding: "UTF-8") }
  opts.on("--rails-json PATH") { |v| options[:rails_json] = File.read(v, encoding: "UTF-8") }
  opts.on("--output PATH") { |v| options[:output] = File.expand_path(v) }
end.parse!

result = RubyAgentSkills::UpstreamDriftWatch.new(
  registry_path: options.fetch(:registry),
  ruby_json: options[:ruby_json],
  rails_json: options[:rails_json]
).call

json = "#{JSON.pretty_generate(result)}\n"
File.write(options[:output], json, encoding: "UTF-8") if options[:output]
puts json
