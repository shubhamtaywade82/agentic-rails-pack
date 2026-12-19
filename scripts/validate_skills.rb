#!/usr/bin/env ruby
# frozen_string_literal: true

require "optparse"
require "yaml"
require_relative "../lib/ruby_agent_skills/version_constraint"

# Agent Skills progressive disclosure: the whole SKILL.md loads on activation,
# so it stays within the specification's recommended budget (500 lines,
# ~5,000 tokens). Deep knowledge moves to skill-local references/ files that
# load on demand, one level deep. The target is this repository's quality bar
# and is reported, not enforced.
MAX_SKILL_LINES = 500
MAX_SKILL_TOKENS = 5_000
TARGET_SKILL_LINES = 350
TARGET_SKILL_TOKENS = 3_500
MAX_REFERENCE_LINES = 500
ALLOWED_SKILL_ENTRIES = %w[SKILL.md references scripts assets].freeze
# Agent Skills specification frontmatter fields (https://agentskills.io/specification).
# The official skills-ref validator rejects any other top-level field.
ALLOWED_FRONTMATTER_FIELDS = %w[name description license compatibility metadata allowed-tools].freeze
# A skill must work when installed on its own (for example `npx skills add --skill`),
# so it names other skills and patterns instead of pointing at repository paths.
REPOSITORY_PATH_REFERENCE = %r{\b(?:skills/[a-z0-9-]+/SKILL\.md|patterns/[a-z0-9-]+/[a-z0-9-]+\.md)}

# Deterministic estimate (about four bytes per token for English Markdown);
# never reported as a measured tokenizer count.
def estimated_tokens(text)
  (text.bytesize / 4.0).ceil
end

options = { root: File.expand_path("..", __dir__) }
OptionParser.new do |opts|
  opts.banner = "usage: ruby scripts/validate_skills.rb [--root PATH]"
  opts.on("--root PATH", "Repository root to validate") { |value| options[:root] = File.expand_path(value) }
end.parse!

ROOT = options[:root]
manifest_path = File.join(ROOT, "skill-manifest.yml")

abort "missing skill-manifest.yml" unless File.file?(manifest_path)

manifest = YAML.safe_load(File.read(manifest_path, encoding: "UTF-8"), permitted_classes: [], aliases: false)
skills_manifest = manifest.fetch("skills")

skill_files = Dir[File.join(ROOT, "skills", "*", "SKILL.md")].sort
abort "no SKILL.md files found" if skill_files.empty?

names = Set.new
errors = []
registered_patterns = manifest.fetch("patterns", {}).values
                              .flat_map { |entry| Array(entry["paths"]) }
                              .to_set { |path| File.basename(path, ".md") }
above_target = []
reference_count = 0

skill_files.each do |path|
  relative = path.delete_prefix(ROOT + "/")
  folder = File.basename(File.dirname(path))
  text = File.read(path, encoding: "UTF-8")

  unless text.start_with?("---\n")
    errors << (relative + ": missing YAML frontmatter")
    next
  end

  closing = text.index("\n---\n", 4)

  unless closing
    errors << (relative + ": unterminated YAML frontmatter")
    next
  end

  frontmatter_text = text[4...closing]

  begin
    metadata = YAML.safe_load(frontmatter_text, permitted_classes: [], aliases: false)
  rescue Psych::Exception => e
    errors << (relative + ": invalid frontmatter: " + e.message)
    next
  end

  unless metadata.is_a?(Hash)
    errors << (relative + ": frontmatter must be a mapping")
    next
  end

  (metadata.keys - ALLOWED_FRONTMATTER_FIELDS).each do |field|
    errors << (relative + ": frontmatter field #{field} is not in the Agent Skills specification; " \
                          "allowed: #{ALLOWED_FRONTMATTER_FIELDS.join(', ')}")
  end

  name = metadata["name"]
  description = metadata["description"]
  license = metadata["license"]
  compatibility = metadata["compatibility"]
  metadata_field = metadata["metadata"]
  allowed_tools = metadata["allowed-tools"]

  if !name.is_a?(String) || name.strip.empty?
    errors << (relative + ": name must be a non-empty string")
  else
    errors << (relative + ": name must be <= 64 characters") if name.length > 64
    unless name.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)
      errors << (relative + ": name must use lowercase letters, numbers, and single hyphens")
    end
    errors << (relative + ": name must match directory " + folder) unless name == folder
    errors << (relative + ": duplicate skill name " + name) unless names.add?(name)
    errors << (relative + ": missing from skill-manifest.yml") unless skills_manifest.key?(name)
  end

  if !description.is_a?(String) || description.strip.empty?
    errors << (relative + ": description must be a non-empty string")
  elsif description.length > 1_024
    errors << (relative + ": description must be <= 1024 characters")
  end

  if metadata.key?("license") && !license.is_a?(String)
    errors << (relative + ": license must be a string")
  end

  if metadata.key?("compatibility")
    unless compatibility.is_a?(String) && !compatibility.strip.empty?
      errors << (relative + ": compatibility must be a non-empty string")
    end
    if compatibility.is_a?(String) && compatibility.length > 500
      errors << (relative + ": compatibility must be <= 500 characters")
    end
  end

  entry = skills_manifest.is_a?(Hash) ? skills_manifest[folder] : nil
  manifest_compat = entry.is_a?(Hash) ? entry["compatibility"] : nil
  if metadata.key?("compatibility") && (!manifest_compat.is_a?(Hash) || manifest_compat.empty?)
    errors << "#{relative}: compatibility frontmatter requires a compatibility constraint mapping in skill-manifest.yml"
  elsif !metadata.key?("compatibility") && manifest_compat.is_a?(Hash) && !manifest_compat.empty?
    errors << "#{relative}: skill-manifest.yml compatibility mapping requires compatibility frontmatter in SKILL.md"
  end
  if manifest_compat.is_a?(Hash)
    manifest_compat.each_value do |req|
      RubyAgentSkills::VersionConstraint.validate(req.to_s)
    rescue RubyAgentSkills::VersionConstraint::InvalidRequirement => e
      errors << "skill-manifest.yml compatibility for #{folder}: #{e.message}"
    end
  end

  if metadata.key?("metadata")
    valid_metadata = metadata_field.is_a?(Hash) &&
                     metadata_field.all? { |key, value| key.is_a?(String) && value.is_a?(String) }
    unless valid_metadata
      errors << (relative + ": metadata must be a mapping of string keys to string values")
    end
  end

  if metadata.key?("allowed-tools") && !allowed_tools.is_a?(String)
    errors << (relative + ": allowed-tools must be a string")
  end

  body = text[(closing + 5)..] || ""

  required_sections = {
    "Purpose" => /## Purpose\b/,
    "Activate when" => /## Activate when\b/,
    "Repository inspection" => /## Repository inspection\b/,
    "Agent review checklist" => /## Agent review checklist\b/,
    "Verification" => /## Verification\b/,
    "Source foundation" => /## Source foundation\b/
  }

  required_sections.each do |label, pattern|
    errors << (relative + ": missing #{label} section") unless body.match?(pattern)
  end

  procedural = /(decision rules|procedure|process|change|refactor|debug|test|review|verification|release|initialization|loading|parsing|migration|generation|loop|workflow)/i
  failure_modes = /(anti-pattern|failure|risk|security|avoid|never|do not|pitfall|common trap|common mistake)/i

  errors << (relative + ": missing implementation/decision guidance") unless body.match?(procedural)
  unless body.match?(failure_modes)
    errors << (relative + ": missing failure/risk/avoidance guidance")
  end

  line_count = text.lines.length
  tokens = estimated_tokens(text)
  if line_count > MAX_SKILL_LINES
    errors << "#{relative}: #{line_count} lines exceeds the #{MAX_SKILL_LINES}-line SKILL.md limit; move deep knowledge to references/"
  end
  if tokens > MAX_SKILL_TOKENS
    errors << "#{relative}: ~#{tokens} estimated tokens exceeds the #{MAX_SKILL_TOKENS}-token SKILL.md limit; move deep knowledge to references/"
  end
  if line_count > TARGET_SKILL_LINES || tokens > TARGET_SKILL_TOKENS
    above_target << "#{folder} (#{line_count} lines, ~#{tokens} tokens)"
  end

  skill_dir = File.dirname(path)
  Dir[File.join(skill_dir, "**", "*.md")].sort.each do |file|
    File.read(file, encoding: "UTF-8").each_line.with_index(1) do |line, number|
      reference = line[REPOSITORY_PATH_REFERENCE]
      next unless reference

      errors << "#{file.delete_prefix("#{ROOT}/")}:#{number}: repository path #{reference} does not " \
                "exist in a standalone install; name the skill or pattern instead"
    end
  end

  (Dir.children(skill_dir) - ALLOWED_SKILL_ENTRIES).sort.each do |entry|
    errors << "#{relative}: unexpected skill entry #{entry}; allowed: #{ALLOWED_SKILL_ENTRIES.join(', ')}"
  end

  references_dir = File.join(skill_dir, "references")
  reference_files = []
  if File.directory?(references_dir)
    Dir.children(references_dir).sort.each do |entry|
      entry_path = File.join(references_dir, entry)
      if File.directory?(entry_path) || !entry.end_with?(".md")
        errors << "#{relative}: references/#{entry} must be a Markdown file directly under references/ (one level deep)"
      else
        reference_files << entry
      end
    end
  end

  linked = body.scan(%r{\]\((references/[^)\s#]+)\)}).flatten.uniq
  mentioned = body.scan(%r{\breferences/[A-Za-z0-9._-]+\.md\b}).uniq
  (linked | mentioned).each do |target|
    unless File.file?(File.join(skill_dir, target))
      errors << "#{relative}: reference #{target} does not exist"
    end
  end
  reference_files.each do |entry|
    unless linked.include?("references/#{entry}")
      errors << "#{relative}: references/#{entry} is not linked from SKILL.md"
    end
  end

  if reference_files.any?
    references_section = body[/^## References\n(.*?)(?=^## |\z)/m, 1]
    if references_section.nil?
      errors << "#{relative}: skills with references/ must index them in a ## References section"
    else
      references_section.scan(/^\|.*\|$/).each do |row|
        cells = row.split("|").map(&:strip)
        next unless cells.any? { |cell| cell.include?("](references/") }

        cells.last.to_s.scan(/`([a-z0-9-]+)`/).flatten.each do |pattern|
          unless registered_patterns.include?(pattern)
            errors << "#{relative}: References names unregistered pattern #{pattern}"
          end
        end
      end
    end
  end

  reference_files.each do |entry|
    reference_count += 1
    reference_relative = "#{File.dirname(relative)}/references/#{entry}"
    reference_text = File.read(File.join(references_dir, entry), encoding: "UTF-8")
    unless reference_text.start_with?("# ")
      errors << "#{reference_relative}: must start with a level-1 heading"
    end
    if reference_text.lines.length > MAX_REFERENCE_LINES
      errors << "#{reference_relative}: #{reference_text.lines.length} lines exceeds the #{MAX_REFERENCE_LINES}-line reference limit; split by knowledge boundary"
    end
    chained = reference_text.scan(/\]\(([^)\s#]+\.md)(?:#[^)]*)?\)/).flatten.grep_v(%r{\Ahttps?://})
    chained |= reference_text.scan(%r{\breferences/[A-Za-z0-9._-]+\.md\b})
    chained.each do |target|
      errors << "#{reference_relative}: links to #{target}; reference files must stay one level deep"
    end
  end
end

skill_files.each do |path|
  folder = File.basename(File.dirname(path))
  entry = skills_manifest[folder]
  next unless entry

  expected = path.delete_prefix(ROOT + "/")
  actual = entry["path"]

  unless actual == expected
    errors << ("manifest path mismatch for " + folder + ": " + actual.to_s + " != " + expected)
  end
end

skills_manifest.each do |name, entry|
  path = entry["path"]
  full_path = File.join(ROOT, path)

  unless File.file?(full_path)
    errors << ("manifest skill " + name + " points to missing file " + path)
  end
end

errors << "manifest missing defaults mapping" unless manifest["defaults"].is_a?(Hash)

if errors.any?
  warn(errors.map { |error| "ERROR: " + error })
  abort errors.length.to_s + " validation error(s)"
end

puts "Validated " + skill_files.length.to_s + " skills."
puts "Manifest contains " + skills_manifest.length.to_s + " skills."
puts "Skill contract: frontmatter + activation + inspection + review + verification + source + decision/failure guidance"
puts "Agent Skills frontmatter: name <= 64 chars; description <= 1024 chars; compatibility <= 500 chars"
puts "Size policy: SKILL.md <= #{MAX_SKILL_LINES} lines and <= ~#{MAX_SKILL_TOKENS} estimated tokens; " \
     "#{reference_count} references, one level deep, each <= #{MAX_REFERENCE_LINES} lines"
unless above_target.empty?
  puts "Above the #{TARGET_SKILL_LINES}-line / ~#{TARGET_SKILL_TOKENS}-token target (#{above_target.length}): #{above_target.join(', ')}"
end
