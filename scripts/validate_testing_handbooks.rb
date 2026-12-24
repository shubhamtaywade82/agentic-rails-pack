#!/usr/bin/env ruby
# frozen_string_literal: true

require "optparse"
require "open3"
require "rbconfig"
require "yaml"

options = { root: File.expand_path("..", __dir__) }
OptionParser.new { |opts|
  opts.banner = "usage: ruby scripts/validate_testing_handbooks.rb [--root PATH]"
  opts.on("--root PATH", "Repository root to validate") do |value|
    options[:root] = File.expand_path(value)
  end
}.parse!

root = options[:root]
docs_dir = File.join(root, "docs", "testing")
paths = {
  "README" => File.join(docs_dir, "README.md"),
  "RSpec" => File.join(docs_dir, "RSPEC.md"),
  "Minitest" => File.join(docs_dir, "MINITEST.md"),
}
errors = []
paths.each do |label, path|
  errors << "missing #{label} handbook: #{path}" unless File.file?(path)
end
abort errors.join("\n") unless errors.empty?

contents = paths.transform_values { |path| File.read(path, encoding: "UTF-8") }
readme = contents.fetch("README")
rspec = contents.fetch("RSpec")
minitest = contents.fetch("Minitest")

def validate_document_versions(release, rspec, minitest, errors)
  { "RSpec" => rspec, "Minitest" => minitest }.each do |label, text|
    version = text[/^> \*\*Version:\*\*\s*([0-9]+\.[0-9]+\.[0-9]+)\s*$/, 1]
    next if version == release

    errors << "#{label} handbook version #{version.inspect} does not match README release #{release.inspect}"
  end
end

def pinned_rspec_core_version(root, errors)
  lock_path = File.join(root, "Gemfile.lock")
  unless File.file?(lock_path)
    errors << "missing Gemfile.lock; cannot verify the repository's RSpec compatibility baseline"
    return
  end

  lock = File.read(lock_path, encoding: "UTF-8")
  version = lock[/^    rspec-core \(([^)]+)\)$/, 1]
  errors << "Gemfile.lock does not pin rspec-core" unless version
  if version && version.split(".").first(2) != %w[3 13]
    errors << "handbook compatibility audit expects the repository's RSpec 3.13 line; " \
              "Gemfile.lock pins #{version}"
  end
  version
end

def extract_release(readme, rspec, minitest, root, errors)
  release = readme[/\*\*Current documentation release:\s*([0-9]+\.[0-9]+\.[0-9]+)\*\*/, 1]
  errors << "README is missing a semantic current documentation release" unless release
  validate_document_versions(release, rspec, minitest, errors)
  [release, pinned_rspec_core_version(root, errors)]
end

def fence_language(line)
  match = line.match(/\A\x60\x60\x60([^\s\x60]*)/)
  match && match[1].downcase
end

def read_fence(lines, start_index, language)
  body = +""
  index = start_index + 1
  while index < lines.length && !lines[index].match?(/^\x60\x60\x60\s*$/)
    body << lines[index]
    index += 1
  end

  block = { language:, body:, line: start_index + 1, unclosed: index >= lines.length }
  [block, index + 1]
end

def code_blocks(text)
  lines = text.lines
  blocks = []
  index = 0
  while index < lines.length
    language = fence_language(lines[index])
    if language
      block, index = read_fence(lines, index, language)
      blocks << block
      break if block[:unclosed]
    else
      index += 1
    end
  end
  blocks
end

def validate_ruby_syntax(code, location, errors)
  if defined?(RubyVM::InstructionSequence)
    RubyVM::InstructionSequence.compile(code, location, location)
  else
    require("ripper")
    errors << "#{location}: Ruby parser rejected code block" unless Ripper.sexp(code)
  end
rescue SyntaxError => e
  errors << "#{location}: Ruby syntax error: #{e.message.lines.first.strip}"
end

def validate_framework_boundary(label, code, location, errors)
  minitest_api = /Minitest::(?:Test|Mock|Unit)|^\s*class\s+\w+Test\s*<\s*(?:ActiveSupport::TestCase|Minitest::Test)|^\s*assert(?:_[a-z]+)?\s*\(/
  rspec_api = %r{
    \bRSpec\.describe\b
    |\bRSpec::(?:Expectations|Mocks)\b
    |\binstance_double\s*\(
    |\bhave_enqueued_(?:job|mail)\s*\(
  }x
  if label == "RSpec" && code.match?(minitest_api)
    errors << "#{location}: Minitest example/API embedded in RSpec handbook"
  elsif label == "Minitest" && code.match?(rspec_api)
    errors << "#{location}: RSpec example/API embedded in Minitest handbook"
  end
end

def validate_ruby_block(label, code, location, counts, errors)
  counts["Ruby"] += 1
  validate_ruby_syntax(code, location, errors)
  validate_framework_boundary(label, code, location, errors)
end

def validate_shell_block(language, code, location, counts, errors)
  command = language == "bash" ? "bash" : "sh"
  counts[language == "bash" ? "Bash" : "Shell"] += 1
  _out, err, status = Open3.capture3(command, "-n", stdin_data: code)
  errors << "#{location}: #{command} syntax error: #{err.lines.first&.strip}" unless status.success?
end

def validate_yaml_block(code, location, counts, errors)
  counts["YAML"] += 1
  YAML.parse(code)
rescue Psych::Exception => e
  errors << "#{location}: YAML syntax error: #{e.message.lines.first.strip}"
end

def validate_code_block(label, block, counts, errors)
  location = "#{label}.md:#{block[:line]}"
  if block[:unclosed]
    errors << "#{location}: unclosed fenced code block"
    return
  end

  code = block[:body]
  case block[:language]
  when "ruby", "rb"
    validate_ruby_block(label, code, location, counts, errors)
  when "bash", "sh", "shell"
    validate_shell_block(block[:language], code, location, counts, errors)
  when "yaml", "yml"
    validate_yaml_block(code, location, counts, errors)
  end
end

RUBY_LANGUAGES = %w[ruby rb].freeze

def validate_document_blocks(label, text, syntax_counts, errors)
  ruby_count = 0
  code_blocks(text).each do |block|
    ruby_count += 1 if RUBY_LANGUAGES.include?(block[:language])
    validate_code_block(label, block, syntax_counts, errors)
  end
  ruby_count
end

def validate_section_numbers(label, text, errors)
  numbers = text.scan(/^## (\d+)\./).flatten.map(&:to_i)
  return if numbers == (1..numbers.length).to_a

  errors << "#{label} top-level numbered sections are not contiguous"
end

def heading_slug(heading)
  heading.sub(/\s+#+\s*\z/, "").downcase
         .gsub(/[`*_~]/, "")
         .gsub("&", "and")
         .gsub(/[^\p{Alnum}\p{M}\s-]/u, "")
         .strip
         .gsub(/\s+/, "-")
         .squeeze("-")
end

def heading_slugs(text)
  counts = Hash.new(0)
  slugs = []
  text.lines.each do |line|
    match = line.match(/^#+\s+(.+?)\s*#*\s*$/)
    next unless match

    slug = heading_slug(match[1])
    count = counts[slug]
    counts[slug] += 1
    slugs << (count.zero? ? slug : "#{slug}-#{count}")
  end
  slugs
end

def validate_readme_anchors(readme, documents, errors)
  documents.each do |filename, text|
    slugs = heading_slugs(text)
    readme.scan(/\]\(#{Regexp.escape(filename)}#([^\s)]+)\)/).flatten.each do |anchor|
      next if slugs.include?(anchor)

      errors << "README link #{filename}##{anchor} does not match a handbook heading"
    end
  end
end

def validate_index(readme, rspec, minitest, errors)
  validate_readme_anchors(readme, { "RSPEC.md" => rspec, "MINITEST.md" => minitest }, errors)
  return if readme.include?("RSpec") && readme.include?("Minitest")

  errors << "README coverage index must identify both test frameworks"
end

release, rspec_core_version = extract_release(readme, rspec, minitest, root, errors)
ruby_counts = {}
syntax_counts = Hash.new(0)
{ "RSpec" => rspec, "Minitest" => minitest }.each do |label, text|
  ruby_counts[label] = validate_document_blocks(label, text, syntax_counts, errors)["Ruby"]
  validate_section_numbers(label, text, errors)
end
validate_index(readme, rspec, minitest, errors)

puts "Testing handbook validation"
puts "  release: #{release || 'missing'}"
puts "  locked RSpec Core: #{rspec_core_version || 'missing'}"
puts "  Ruby blocks: RSpec #{ruby_counts.fetch('RSpec', 0)}, Minitest #{ruby_counts.fetch('Minitest', 0)}"
puts "  syntax-checked blocks: #{syntax_counts.sort.map { |name, count| "#{name}=#{count}" }.join(', ')}"

if errors.any?
  errors.each { |error| warn "ERROR: #{error}" }
  abort "#{errors.length} testing handbook validation error(s)"
end

puts "Testing handbook validation passed."
