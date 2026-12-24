#!/usr/bin/env ruby
# frozen_string_literal: true

require "optparse"
require "ripper"
require "uri"

options = { root: File.expand_path("..", __dir__) }
OptionParser.new do |parser|
  parser.banner = "usage: ruby scripts/validate_testing_handbooks.rb [--root PATH]"
  parser.on("--root PATH", "Repository root to validate") do |value|
    options[:root] = File.expand_path(value)
  end
end.parse!

root = options.fetch(:root)
docs_dir = File.join(root, "docs", "testing")
paths = %w[README.md RSPEC.md MINITEST.md].to_h do |name|
  [name, File.join(docs_dir, name)]
end
errors = []

paths.each do |name, path|
  errors << "missing docs/testing/#{name}" unless File.file?(path)
end
abort(errors.join("\n")) unless errors.empty?

sources = paths.transform_values { |path| File.read(path, encoding: "UTF-8") }
readme = sources.fetch("README.md")
rspec = sources.fetch("RSPEC.md")
minitest = sources.fetch("MINITEST.md")

release = readme[/Current documentation release:\s*(\d+\.\d+\.\d+)/, 1]
errors << "README.md is missing a semantic current documentation release" unless release

{ "RSPEC.md" => rspec, "MINITEST.md" => minitest }.each do |name, source|
  version = source[/^> \*\*Version:\*\*\s*(\d+\.\d+\.\d+)/, 1]
  next if release && version == release

  errors << "#{name} version #{version.inspect} does not match README release #{release.inspect}"
end

unless readme.match?(/\[RSPEC\.md\]\(RSPEC\.md\)/) &&
       readme.match?(/\[MINITEST\.md\]\(MINITEST\.md\)/)
  errors << "README.md must link to both framework-specific handbooks"
end

ruby_blocks = {}
section_counts = {}
sources.each do |name, source|
  fence_count = 0
  blocks = []
  current_language = nil
  current_lines = []

  source.each_line do |line|
    if (match = line.match(/^\s*```([^`]*)\s*$/))
      fence_count += 1
      if current_language.nil?
        current_language = match[1].strip.split.first.to_s.downcase
        current_lines = []
      else
        blocks << current_lines.join if current_language == "ruby"
        current_language = nil
        current_lines = []
      end
    elsif !current_language.nil?
      current_lines << line
    end
  end

  unless current_language.nil? && fence_count.even?
    errors << "#{name} contains an unclosed Markdown code fence"
  end

  ruby_blocks[name] = blocks
  section_numbers = source.scan(/^##\s+(\d+)\.\s+/).flatten.map(&:to_i)
  expected_numbers = (1..section_numbers.length).to_a
  unless section_numbers == expected_numbers
    errors << "#{name} top-level sections are not contiguous: #{section_numbers.inspect}"
  end
  section_counts[name] = section_numbers.length
end

ruby_blocks.each do |name, blocks|
  blocks.each_with_index do |code, index|
    next if code.strip.empty? || !Ripper.sexp(code).nil?

    errors << "#{name} Ruby block #{index + 1} is not syntactically valid"
  rescue SyntaxError => error
    errors << "#{name} Ruby block #{index + 1}: #{error.message}"
  end
end

if ruby_blocks.fetch("MINITEST.md").any? do |code|
     code.match?(/\bRSpec\.describe\b|\bRSpec::|\binstance_double\s*\(/)
   end
  errors << "MINITEST.md contains RSpec-specific Ruby examples"
end
if ruby_blocks.fetch("RSPEC.md").any? do |code|
     code.match?(/\bMinitest::(?:Test|Mock)\b|\bActiveSupport::TestCase\b/)
   end
  errors << "RSPEC.md contains Minitest-specific Ruby examples"
end

# Resolve relative links in the handbooks, including repository-level skills
# and pattern references. External URLs are governed by source review instead.
def heading_slug(heading)
  value = heading.gsub(/`([^`]*)`/, '\\1').gsub(/<[^>]+>/, "")
  value.downcase.gsub(/[^a-z0-9 _-]/, "").strip.gsub(/\s+/, "-").gsub(/-+/, "-")
end

heading_cache = {}
sources.each do |name, source|
  source.scan(/!?\[[^\]]*\]\((<[^>]+>|[^)\s]+)(?:\s+["'][^)]*["'])?\)/).flatten.each do |raw_target|
    target = raw_target.delete_prefix("<").delete_suffix(">")
    next if target.match?(/\A[a-z][a-z0-9+.-]*:/i) || target.start_with?("//")

    target_path, anchor = target.split("#", 2)
    source_path = paths.fetch(name)
    resolved = if target_path.empty?
                 source_path
               else
                 File.expand_path(URI::DEFAULT_PARSER.unescape(target_path), File.dirname(source_path))
               end
    unless File.exist?(resolved)
      errors << "#{name} has a broken local link: #{target}"
      next
    end

    next if anchor.nil? || anchor.empty?

    headings = heading_cache[resolved] ||= File.read(resolved, encoding: "UTF-8").lines.filter_map do |line|
      match = line.match(/^\s*#+\s+(.+?)\s*#*\s*$/)
      match && heading_slug(match[1])
    end
    unless headings.include?(anchor.downcase)
      errors << "#{name} links to missing anchor #{anchor.inspect} in #{target_path.empty? ? name : target_path}"
    end
  end
end

puts "Testing handbook validation"
puts "  release: #{release}"
puts "  RSpec sections: #{section_counts.fetch('RSPEC.md')}"
puts "  Minitest sections: #{section_counts.fetch('MINITEST.md')}"
puts "  RSpec Ruby blocks: #{ruby_blocks.fetch('RSPEC.md').length}"
puts "  Minitest Ruby blocks: #{ruby_blocks.fetch('MINITEST.md').length}"
if errors.any?
  errors.each { |error| warn "ERROR: #{error}" }
  abort "#{errors.length} testing handbook validation error(s)"
end
puts "Testing handbook validation passed."
