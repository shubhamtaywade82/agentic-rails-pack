#!/usr/bin/env ruby
# frozen_string_literal: true

require_relative "../lib/ruby_agent_skills/architecture_profile"

root = File.expand_path("..", __dir__)
result = RubyAgentSkills::ArchitectureProfile.validate_catalogs(root)

puts "Architecture catalog audit"
puts "  status: #{result['status']}"
result.fetch("counts", {}).each do |name, count|
  puts "  #{name}: #{count}"
end

if result["errors"].any?
  result["errors"].each { |error| warn "ERROR: #{error}" }
  abort "Architecture catalog audit failed (#{result['errors'].length} error(s))."
end

puts "Architecture catalog audit passed."
