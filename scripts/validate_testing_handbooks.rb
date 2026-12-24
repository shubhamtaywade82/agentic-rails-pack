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

release = readme[/\*\*Current documentation release:\s*([0-9]+\.[0-9]+\.[0-9]+)\*\*/, 1]
errors << "README is missing a semantic current documentation release" unless release

{ "RSpec" => rspec, "Minitest" => minitest }.each do |label, text|
  version = text[/^> \*\*Version:\*\*\s*([0-9]+\.[0-9]+\.[0-9]+)\s*$/, 1]
  unless version == release
    errors << "#{label} handbook version #{version.inspect} does not match README release #{release.inspect}"
  end
end

lock_path = File.join(root, "Gemfile.lock")
if File.file?(lock_path)
  lock = File.read(lock_path, encoding: "UTF-8")
  rspec_core_version = lock[/^    rspec-core \(([^)]+)\)$/, 1]
  errors << "Gemfile.lock does not pin rspec-core" unless rspec_core_version
  if rspec_core_version && rspec_core_version.split(".").first(2) != %w[3 13]
    errors << "handbook compatibility audit expects the repository's RSpec 3.13 line; " \
              "Gemfile.lock pins #{rspec_core_version}"
  end
else
  errors << "missing Gemfile.lock; cannot verify the repository's RSpec compatibility baseline"
end

RSPEC_MINITEST_LEAK = Regexp.union(
  /Minitest::(?:Test|Mock|Unit)/,
  /^\s*class\s+\w+Test\s*<\s*(?:ActiveSupport::TestCase|Minitest::Test)/,
  /^\s*assert(?:_[a-z]+)?\s*\(/,
)
MINITEST_RSPEC_LEAK = Regexp.union(
  /\bRSpec\.describe\b/,
  /\bRSpec::(?:Expectations|Mocks)\b/,
  /\binstance_double\s*\(/,
  /\bhave_enqueued_(?:job|mail)\s*\(/,
)

# rubocop:disable-next Metrics/AbcSize
def code_blocks(text)
  blocks = []
  lines = text.lines
  index = 0
  while index < lines.length
    opening = lines[index].match(/^\x60\x60\x60([^` ]*(?: [^`]*)?)\s*$/)
    unless opening
      index += 1
      next
    end

    start_line = index + 1
    language = opening[1].strip.split(/\s+/, 2).first.to_s.downcase
    index += 1
    body = +""
    while index < lines.length && !lines[index].match?(/^\x60\x60\x60\s*$/)
      body << lines[index]
      index += 1
    end

    if index >= lines.length
      blocks << { language:, body:, line: start_line, unclosed: true }
      break
    end

    blocks << { language:, body:, line: start_line, unclosed: false }
    index += 1
  end
  blocks
end

ruby_counts = {}
syntax_counts = Hash.new(0)

def validate_code_block(label, block, errors, ruby_counts, syntax_counts)
  location = "#{label}.md:#{block[:line]}"
  if block[:unclosed]
    errors << "#{location}: unclosed fenced code block"
    return
  end

  dispatch_code_validation(label, block, location, errors, ruby_counts, syntax_counts)
end

def dispatch_code_validation(label, block, location, errors, ruby_counts, syntax_counts)
  code = block[:body]
  case block[:language]
  when "ruby", "rb" then validate_ruby_handbook_block(label, code, location, errors, ruby_counts, syntax_counts)
  when "bash" then validate_bash_handbook_block(location, code, errors, syntax_counts)
  when "sh", "shell" then validate_shell_handbook_block(location, code, errors, syntax_counts)
  when "yaml", "yml" then validate_yaml_handbook_block(location, code, errors, syntax_counts)
  end
end

def validate_ruby_handbook_block(label, code, location, errors, ruby_counts, syntax_counts)
  ruby_counts[label] = ruby_counts.fetch(label, 0) + 1
  syntax_counts["Ruby"] += 1
  validate_ruby_code(location, code, errors)
  if label == "RSpec" && code.match?(RSPEC_MINITEST_LEAK)
    errors << "#{location}: Minitest example/API embedded in RSpec handbook"
  elsif label == "Minitest" && code.match?(MINITEST_RSPEC_LEAK)
    errors << "#{location}: RSpec example/API embedded in Minitest handbook"
  end
end

def validate_bash_handbook_block(location, code, errors, syntax_counts)
  syntax_counts["Bash"] += 1
  _out, err, status = Open3.capture3("bash", "-n", stdin_data: code)
  errors << "#{location}: Bash syntax error: #{err.lines.first&.strip}" unless status.success?
end

def validate_shell_handbook_block(location, code, errors, syntax_counts)
  syntax_counts["Shell"] += 1
  _out, err, status = Open3.capture3("sh", "-n", stdin_data: code)
  errors << "#{location}: shell syntax error: #{err.lines.first&.strip}" unless status.success?
end

def validate_yaml_handbook_block(location, code, errors, syntax_counts)
  syntax_counts["YAML"] += 1
  begin
    YAML.parse(code)
  rescue Psych::Exception => e
    errors << "#{location}: YAML syntax error: #{e.message.lines.first.strip}"
  end
end

def validate_ruby_code(location, code, errors)
  if defined?(RubyVM::InstructionSequence)
    RubyVM::InstructionSequence.compile(code, location, location)
  else
    require("ripper")
    errors << "#{location}: Ruby parser rejected code block" unless Ripper.sexp(code)
  end
rescue SyntaxError => e
  errors << "#{location}: Ruby syntax error: #{e.message.lines.first.strip}"
end

{ "RSpec" => rspec, "Minitest" => minitest }.each do |label, text|
  code_blocks(text).each do |block|
    validate_code_block(label, block, errors, ruby_counts, syntax_counts)
  end
  numbers = text.scan(/^## (\d+)\./).flatten.map(&:to_i)
  errors << "#{label} top-level numbered sections are not contiguous" unless numbers == (1..numbers.length).to_a
end

def heading_slug(heading)
  heading = heading.sub(/\s+#+\s*\z/, "")
  heading.downcase
         .gsub(/[`*_~]/, "")
         .gsub("&", "and")
         .gsub(/[^\p{Alnum}\p{M}\s-]/u, "")
         .strip
         .gsub(/\s+/, "-")
         .squeeze("-")
end

{ "RSPEC.md" => rspec, "MINITEST.md" => minitest }.each do |filename, text|
  headings = text.lines.filter_map do |line|
    match = line.match(/^#+\s+(.+?)\s*#*\s*$/)
    match && match[1]
  end
  counts = Hash.new(0)
  slugs = {}
  headings.each do |heading|
    slug = heading_slug(heading)
    count = counts[slug]
    counts[slug] += 1
    slugs[count.zero? ? slug : "#{slug}-#{count}"] = true
  end

  readme.scan(/\]\(#{Regexp.escape(filename)}#([^\s)]+)\)/).flatten.each do |anchor|
    errors << "README link #{filename}##{anchor} does not match a handbook heading" unless slugs.key?(anchor)
  end
end

def markdown_without_fenced_code(text)
  text.gsub(/^\x60\x60\x60.*?^\x60\x60\x60\s*$/m, "")
end

def markdown_destination_targets(text)
  markdown_without_fenced_code(text).scan(/!?\[[^\]]*\]\(([^)]+)\)/).flatten.map do |destination|
    destination.strip.split(/[ \t]+/, 2).first.to_s
  end
end

def external_or_anchor_target?(target)
  return true if target.empty? || target.start_with?("#") || target.start_with?("//")

  target.match?(/\A[a-z][a-z0-9+.-]*:/i)
end

def validate_local_markdown_links(label, text, source_path, errors)
  markdown_destination_targets(text).each do |target|
    next if external_or_anchor_target?(target)

    relative_path = target.split("#", 2).first
    next if relative_path.empty?

    resolved = File.expand_path(relative_path, File.dirname(source_path))
    next if File.file?(resolved) || Dir.exist?(resolved)

    errors << "#{label}: broken local Markdown link #{target.inspect}"
  end
end

def duplicate_heading_anchors(text)
  parent_by_level = {}
  seen = Hash.new(0)
  duplicates = []

  text.lines.each_with_index do |line, index|
    match = line.match(/^(#+)\s+(.+?)\s*#*\s*$/)
    next unless match

    duplicate = record_heading_anchor(match, index, parent_by_level, seen)
    duplicates << duplicate if duplicate
  end

  duplicates
end

def record_heading_anchor(match, index, parent_by_level, seen)
  level = match[1].length
  slug = heading_slug(match[2])
  key = [parent_by_level[level - 1], slug]
  duplicate = seen[key].positive? ? { slug:, line: index + 1 } : nil
  seen[key] += 1
  update_parent_levels(parent_by_level, level, slug)
  duplicate
end

def update_parent_levels(parent_by_level, level, slug)
  parent_by_level.delete_if { |parent_level, _| parent_level >= level }
  parent_by_level[level] = slug
end

source_labels = { "README.md" => "README", "RSPEC.md" => "RSpec", "MINITEST.md" => "Minitest" }
{ "README.md" => readme, "RSPEC.md" => rspec, "MINITEST.md" => minitest }.each do |filename, text|
  source_path = paths.fetch(source_labels.fetch(filename))
  validate_local_markdown_links(filename, text, source_path, errors)
  next if filename == "README.md"

  duplicate_heading_anchors(text).each do |duplicate|
    errors << "#{filename}: duplicate heading anchor #{duplicate[:slug].inspect} at line #{duplicate[:line]}"
  end
end

unless readme.include?("RSpec") && readme.include?("Minitest")
  errors << "README coverage index must identify both test frameworks"
end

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
