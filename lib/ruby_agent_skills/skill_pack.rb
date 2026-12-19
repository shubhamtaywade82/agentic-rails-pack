# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "yaml"
require_relative "version_constraint"

module RubyAgentSkills
  class SkillPack
    class Error < StandardError; end
    class IncompatibleError < Error; end

    attr_reader :root

    def initialize(root:)
      @root = File.expand_path(root)
      @manifest_path = File.join(@root, "skill-manifest.yml")
      @manifest = YAML.safe_load(
        File.read(@manifest_path, encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false
      )
    end

    def materialize(evaluation:, workspace:, runtime_profile: nil, strict_compatibility: false)
      target = File.join(workspace, ".ruby-agent-eval", "skill-pack")
      skills_dir = File.join(target, "skills")
      patterns_dir = File.join(target, "patterns")
      FileUtils.mkdir_p(skills_dir)
      FileUtils.mkdir_p(patterns_dir)

      selected_skills = Array(evaluation.fetch("skills", [])).map(&:to_s)
      compatibility = compatibility_report(evaluation: evaluation,
                                           runtime_profile: runtime_profile || {})
      enforce_compatibility!(compatibility, strict: strict_compatibility)

      selected_patterns = Array(evaluation.fetch("patterns", [])).map do |pattern|
        pattern.to_s.delete_prefix("pattern:")
      end

      skill_files = selected_skills.map do |skill|
        source = @manifest.fetch("skills").fetch(skill).fetch("path")
        destination = File.join(skills_dir, skill, "SKILL.md")
        copy_file(source, destination)
        references = reference_sources(source).map do |reference|
          reference_destination = File.join(skills_dir, skill, "references",
                                            File.basename(reference))
          copy_file(reference, reference_destination)
          { "path" => relative_path(reference_destination), "sha256" => digest(reference) }
        end
        { "id" => skill, "path" => relative_path(destination), "sha256" => digest(source),
          "references" => references }
      end

      pattern_files = selected_patterns.map do |pattern|
        source = resolve_pattern(pattern)
        destination = File.join(patterns_dir, source.delete_prefix("patterns/"))
        copy_file(source, destination)
        { "id" => pattern, "path" => relative_path(destination), "sha256" => digest(source) }
      end

      context_path = File.join(target, "context.md")
      write_context(context_path, evaluation, skill_files, pattern_files)
      context_metrics = build_context_metrics(context_path, selected_skills, skill_files,
                                              pattern_files)
      manifest = {
        "protocol_version" => 1,
        "skills_enabled" => true,
        "skill_manifest_sha256" => Digest::SHA256.file(@manifest_path).hexdigest,
        "skills" => skill_files,
        "patterns" => pattern_files,
        "context_metrics" => context_metrics,
        "compatibility" => compatibility
      }

      manifest_path = File.join(target, "manifest.json")
      File.write(manifest_path, "#{JSON.pretty_generate(manifest)}\n", encoding: "UTF-8")

      {
        "root" => target,
        "skills_dir" => skills_dir,
        "patterns_dir" => patterns_dir,
        "manifest" => manifest_path,
        "context" => context_path,
        "skills" => selected_skills,
        "patterns" => selected_patterns,
        "context_metrics" => context_metrics,
        "compatibility" => compatibility
      }
    end

    def write_baseline_context(evaluation:, workspace:)
      target = File.join(workspace, ".ruby-agent-eval", "skill-pack")
      FileUtils.mkdir_p(target)

      FileUtils.mkdir_p(File.join(target, "skills"))
      FileUtils.mkdir_p(File.join(target, "patterns"))

      context_path = File.join(target, "context.md")
      File.write(
        context_path,
        "# Benchmark task\n\n#{evaluation.fetch('prompt').strip}\n",
        encoding: "UTF-8"
      )
      context_metrics = build_context_metrics(context_path, [], [], [])

      manifest = {
        "protocol_version" => 1,
        "skills_enabled" => false,
        "skill_manifest_sha256" => Digest::SHA256.file(@manifest_path).hexdigest,
        "skills" => [],
        "patterns" => [],
        "context_metrics" => context_metrics
      }
      manifest_path = File.join(target, "manifest.json")
      File.write(manifest_path, "#{JSON.pretty_generate(manifest)}\n", encoding: "UTF-8")

      {
        "root" => target,
        "skills_dir" => File.join(target, "skills"),
        "patterns_dir" => File.join(target, "patterns"),
        "manifest" => manifest_path,
        "context" => context_path,
        "skills" => [],
        "patterns" => [],
        "context_metrics" => context_metrics
      }
    end

    def compatibility_report(evaluation:, runtime_profile:)
      requirements = {}

      Array(evaluation.fetch("skills", [])).map(&:to_s).each do |skill|
        metadata = @manifest.fetch("skills").fetch(skill)
        requirements[skill] =
          VersionConstraint.evaluate(metadata.fetch("compatibility", {}), runtime_profile)
      end

      patterns = Array(evaluation.fetch("patterns", [])).map do |pattern|
        pattern.to_s.delete_prefix("pattern:")
      end
      patterns.each do |pattern|
        source = resolve_pattern(pattern)
        metadata = pattern_metadata(source)
        requirements[pattern] =
          VersionConstraint.evaluate(metadata.fetch("compatibility", {}), runtime_profile)
      end

      statuses = requirements.values.map { |value| value.fetch("status") }
      {
        "status" => aggregate_compatibility_status(statuses),
        "requirements" => requirements
      }
    end

    private

    def enforce_compatibility!(report, strict:)
      status = report.fetch("status")
      return if %w[supported unspecified].include?(status)
      return if status == "unknown" && !strict

      raise IncompatibleError,
            "incompatible skill/pattern compatibility: #{report.fetch('requirements').inspect}"
    end

    def aggregate_compatibility_status(statuses)
      return "unsupported" if statuses.include?("unsupported")
      return "conflict" if statuses.include?("conflict")
      return "unknown" if statuses.include?("unknown")
      return "supported" if statuses.include?("supported")

      "unspecified"
    end

    def pattern_metadata(source)
      path = File.join(@root, source)
      text = File.read(path, encoding: "UTF-8")
      return {} unless text.start_with?("---\n")

      closing = text.index("\n---\n", 4)
      return {} unless closing

      metadata = YAML.safe_load(text[4...closing], permitted_classes: [], aliases: false)
      metadata.is_a?(Hash) ? metadata : {}
    rescue Psych::Exception
      {}
    end

    def resolve_pattern(pattern)
      # A pattern path can be registered under more than one family (for
      # example, also under "testing"); that is a deliberate cross-listing of
      # the same file, not an ambiguous match, so dedupe before comparing.
      paths = @manifest.fetch("patterns").values.flat_map { |entry| entry.fetch("paths") }.uniq
      relative = pattern.delete_prefix("patterns/")
      exact = paths.find { |path| path.delete_prefix("patterns/").delete_suffix(".md") == relative }
      return exact if exact

      candidates = paths.select { |path| File.basename(path, ".md") == File.basename(relative) }
      return candidates.first if candidates.length == 1

      if candidates.length > 1
        raise Error, "ambiguous pattern: #{pattern} (#{candidates.join(', ')})"
      end

      raise Error, "unknown pattern: #{pattern}"
    end

    # Skill-local references load on demand from SKILL.md links, so they ship
    # with the skill; they are one level deep by repository contract.
    def reference_sources(skill_source)
      references_dir = File.join(@root, File.dirname(skill_source), "references")
      Dir[File.join(references_dir, "*.md")].map { |path| path.delete_prefix(@root + File::SEPARATOR) }
    end

    def copy_file(source_relative, destination)
      source = File.join(@root, source_relative)
      raise Error, "missing source file: #{source_relative}" unless File.file?(source)

      FileUtils.mkdir_p(File.dirname(destination))
      FileUtils.cp(source, destination)
    end

    def digest(source_relative)
      Digest::SHA256.file(File.join(@root, source_relative)).hexdigest
    end

    def relative_path(path)
      path.sub(%r{\A.*?/(\.ruby-agent-eval/.*)\z}, "\\1")
    end

    def build_context_metrics(context_path, selected_skills, skill_files, pattern_files)
      reference_paths = skill_files.flat_map do |entry|
        entry.fetch("references").map { |ref| ref.fetch("path") }
      end
      {
        "skills_loaded" => skill_files.length,
        "skill_ids" => selected_skills,
        "skill_paths" => skill_files.map { |entry| entry.fetch("path") },
        "references_loaded" => reference_paths.length,
        "reference_paths" => reference_paths,
        "patterns_loaded" => pattern_files.length,
        "tokens_loaded" => (File.size(context_path) / 4.0).ceil
      }
    end

    def write_context(path, evaluation, skill_files, pattern_files)
      lines = ["# Benchmark task", "", evaluation.fetch("prompt").strip, "", "# Enabled skills"]

      skill_files.each do |entry|
        lines << ""
        lines << "## #{entry.fetch('id')}"
        lines << File.read(
          File.join(root,
                    @manifest.fetch("skills").fetch(entry.fetch("id")).fetch("path")), encoding: "UTF-8"
        ).strip
        next if entry.fetch("references").empty?

        lines << ""
        lines << "References for #{entry.fetch('id')} load on demand from `#{File.dirname(entry.fetch('path'))}/references/`."
      end

      unless pattern_files.empty?
        lines << ""
        lines << "# Enabled patterns"
        pattern_files.each do |entry|
          lines << ""
          lines << "## #{entry.fetch('id')}"
          source = resolve_pattern(entry.fetch("id"))
          lines << File.read(File.join(root, source), encoding: "UTF-8").strip
        end
      end

      File.write(path, "#{lines.join("\n")}\n", encoding: "UTF-8")
    end
  end
end
