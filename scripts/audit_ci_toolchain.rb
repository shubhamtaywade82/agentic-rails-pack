#!/usr/bin/env ruby
# frozen_string_literal: true

ROOT = File.expand_path("..", __dir__)
workflow_files = Dir[File.join(ROOT, ".github", "workflows", "*.yml")]

abort "no GitHub Actions workflow files found" if workflow_files.empty?

errors = []
checkout_usages = []

workflow_files.each do |path|
  text = File.read(path, encoding: "UTF-8")
  text.scan(%r{actions/checkout@(?:([0-9a-f]{40})\s*#\s*(v\d+(?:\.\d+){0,2})|(v\d+(?:\.\d+){0,2}))}).each do |sha, comment_ver, tag_ver|
    version = comment_ver || tag_ver
    checkout_usages << [path.delete_prefix("#{ROOT}/"),
                        sha ? "#{sha.slice(0, 10)} (#{version})" : version]
    next unless version

    major = version.delete_prefix("v").split(".").first.to_i
    if major < 5
      errors << "#{path}: actions/checkout must use Node 24-compatible v5+; found #{version}"
    end
  end
end

errors << "no actions/checkout usage found in workflows" if checkout_usages.empty?

puts "CI toolchain audit"
checkout_usages.each { |path, version| puts "  #{path}: actions/checkout@#{version}" }

if errors.any?
  errors.each { |error| warn "ERROR: #{error}" }
  abort "#{errors.length} CI toolchain audit error(s)"
end

puts "CI toolchain audit passed."
