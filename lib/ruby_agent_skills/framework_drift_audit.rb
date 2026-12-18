# frozen_string_literal: true

require "rubygems/version"
require "yaml"
require_relative "version_constraint"

module RubyAgentSkills
  class FrameworkDriftRegistry
    REQUIRED_FIELDS = %w[
      framework status version symbol match example
      replacement source_url source_section
    ].freeze
    INTRODUCED_FIELDS = %w[
      framework version symbol match example source_url source_section
    ].freeze
    FRAMEWORKS = %w[rails ruby].freeze

    def initialize(path)
      @data = YAML.safe_load(
        File.read(path, encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false
      )
    end

    def entries
      value = (@data || {}).fetch("entries", {})
      value.is_a?(Hash) ? value : {}
    end

    def roots
      policy = (@data || {}).fetch("policy", {})
      roots = policy.is_a?(Hash) ? policy.fetch("scan_roots", []) : []
      roots.is_a?(Array) ? roots : []
    end

    # Positive records: the version in which an API was introduced, each with an
    # official source. Checked by FrameworkIntroducedCheck, not by fence scanning.
    def introduced
      value = (@data || {}).fetch("introduced", {})
      value.is_a?(Hash) ? value : {}
    end

    def introduced_roots
      policy = (@data || {}).fetch("policy", {})
      return ["patterns"] unless policy.is_a?(Hash)

      roots = policy.fetch("introduced_scan_roots", ["patterns"])
      roots.is_a?(Array) ? roots : ["patterns"]
    end

    # Records that pass validation. Invalid records are reported by validation_errors
    # and are excluded here so the version check never sees an unparseable version.
    def valid_introduced
      introduced.select { |id, record| validate_introduced(id, record).empty? }
    end

    def validation_errors
      entries.flat_map { |id, entry| validate_entry(id, entry) } +
        introduced.flat_map { |id, record| validate_introduced(id, record) }
    end

    private

    def validate_entry(id, entry)
      return ["entry #{id} must be a mapping"] unless entry.is_a?(Hash)

      errors = REQUIRED_FIELDS.filter_map do |field|
        "entry #{id} missing #{field}" if entry[field].to_s.strip.empty?
      end
      errors.concat(validate_match(id, entry))
      validate_source_url(id, entry, errors)
      errors
    end

    def validate_introduced(id, record)
      return ["introduced #{id} must be a mapping"] unless record.is_a?(Hash)

      missing = INTRODUCED_FIELDS.filter_map do |field|
        "introduced #{id} missing #{field}" if record[field].to_s.strip.empty?
      end
      return missing if missing.any?

      validate_introduced_fields(id, record) + validate_match(id, record, label: "introduced")
    end

    def validate_introduced_fields(id, record)
      errors = []
      unless FRAMEWORKS.include?(record["framework"])
        errors << "introduced #{id} framework must be one of #{FRAMEWORKS.join(', ')}"
      end
      unless dotted_version?(record["version"])
        errors << "introduced #{id} version must be a dotted version, " \
                  "got #{record['version'].inspect}"
      end
      validate_source_url(id, record, errors, label: "introduced")
      errors
    end

    def dotted_version?(value)
      Gem::Version.new(value.to_s)
      true
    rescue ArgumentError
      false
    end

    def validate_source_url(id, entry, errors, label: "entry")
      return if entry["source_url"].to_s.start_with?("https://")

      errors << "#{label} #{id} source_url must be HTTPS"
    end

    def validate_match(id, entry, label: "entry")
      # Tolerant reads: a missing/typed match or example was already reported
      # as a "missing <field>" validation error above; the audit must still
      # complete and report it instead of raising KeyError here.
      match = entry["match"].to_s
      if match.bytes.any? { |byte| byte <= 31 || byte == 127 }
        return [
          "#{label} #{id} match contains control characters; quote regexes with YAML single quotes"
        ]
      end

      # A regex that cannot match its own example detects nothing; this guards
      # against over-escaping (e.g. '\\b' inside YAML single quotes).
      return [] if Regexp.new(match).match?(entry["example"].to_s)

      ["#{label} #{id} match does not match its example"]
    rescue RegexpError => e
      ["#{label} #{id} has invalid match: #{e.message}"]
    end

    def valid_source_url?(entry)
      entry.fetch("source_url").start_with?("https://")
    end
  end

  class FrameworkDriftScanner
    RUBY_FENCE = /^\x60\x60\x60(?:ruby|rb)[ \t]*$/
    END_FENCE = /^\x60\x60\x60[ \t]*$/
    RUBY_BLOCK = /^\x60\x60\x60(?:ruby|rb)[ \t]*\n(.*?)^\x60\x60\x60[ \t]*$/m
    FRAMEWORK_LABELS = { "rails" => "Rails", "ruby" => "Ruby" }.freeze
    FINDING_FORMAT = [
      "%<relative>s:%<line>d: framework drift %<id>s",
      " (%<status>s %<framework>s %<version>s) uses %<symbol>s;",
      " replace with %<replacement>s"
    ].freeze

    def initialize(root:, entries:, scan_roots:)
      @root = root
      @entries = entries
      @scan_roots = scan_roots
    end

    def call
      @scan_roots.flat_map { |relative| scan_root(relative) }
    end

    private

    def scan_root(relative)
      path = File.join(@root, relative)
      return [] unless Dir.exist?(path)

      Dir[File.join(path, "**", "*.md")].flat_map { |file| scan_file(file) }
    end

    def scan_file(path)
      text = File.read(path, encoding: "UTF-8")
      ruby_blocks(text).flat_map { |start, block| scan_block(path, start, block) }
    end

    def ruby_blocks(text)
      blocks = []
      state = { start: nil, lines: [] }

      text.each_line.with_index do |line, index|
        state, block = advance_ruby_block(state, line, index)
        blocks << block if block
      end

      blocks
    end

    def advance_ruby_block(state, line, index)
      return open_ruby_block(index) if state[:start].nil? && line.match?(RUBY_FENCE)
      return close_ruby_block(state) if state[:start] && line.match?(END_FENCE)

      state[:lines] << line if state[:start]
      [state, nil]
    end

    def open_ruby_block(index)
      [{ start: index + 2, lines: [] }, nil]
    end

    def close_ruby_block(state)
      [{ start: nil, lines: [] }, [state[:start], state[:lines]]]
    end

    def scan_block(path, start_line, lines)
      @entries.flat_map do |id, entry|
        next [] if suppressed?(id, lines)
        # Entries that fail validation (non-mapping, missing or invalid match)
        # are already reported by the registry; scanning must not crash.
        next [] unless entry.is_a?(Hash)

        matcher = regexp_for(entry["match"].to_s)
        next [] unless matcher

        lines.each_with_index.filter_map do |line, offset|
          next unless matcher.match?(line)

          finding(path, start_line + offset, id, entry)
        end
      end
    end

    def regexp_for(source)
      return nil if source.empty?

      Regexp.new(source)
    rescue RegexpError
      nil
    end

    def suppressed?(id, lines)
      lines.any? do |line|
        line.match?(/^\s*#\s*framework-drift:\s*allow\s+#{Regexp.escape(id)}(?:\s|$)/)
      end
    end

    def finding(path, line, id, entry)
      framework = entry["framework"].to_s
      format(
        FINDING_FORMAT.join,
        relative: path.delete_prefix("#{@root}/"),
        line: line,
        id: id,
        framework: FRAMEWORK_LABELS.fetch(framework, framework),
        **finding_fields(entry)
      )
    end

    # Tolerant read: a malformed entry missing a finding field was already
    # reported by validation; the scan must render the finding anyway.
    def finding_fields(entry)
      %w[status version symbol replacement].to_h { |key| [key.to_sym, entry[key].to_s] }
    end
  end

  # Splits markdown bodies into heading-scoped sections and extracts per-section
  # compatibility floors from versioned headings or HTML comment markers.
  class SectionCompatibility
    HEADING = /\A(\#{1,6})\s+(.+?)\s*\z/
    VERSION_HEADING = /\A(Rails|Ruby)\s+(\d+\.\d+)\b/i
    MARKER = /<!--\s*compatibility:\s*(rails|ruby)\s+(.+?)\s*-->/i

    def self.sections(text)
      new.sections(text)
    end

    def sections(text)
      body = text.sub(FrameworkIntroducedCheck::FRONTMATTER, "")
      split_sections(body).reject { |section| section[:compatibility].empty? }
    end

    private

    def split_sections(body)
      state = { stack: [], current: { compatibility: {}, text: +"" }, list: [] }
      body.each_line { |line| advance(state, line) }
      state[:list] << state[:current]
    end

    def advance(state, line)
      if (heading = HEADING.match(line))
        flush_section(state, heading)
      else
        apply_marker(state[:current][:compatibility], line)
      end
      state[:current][:text] << line
    end

    def flush_section(state, heading)
      state[:list] << state[:current]
      update_stack(state[:stack], heading[1].length, heading[2])
      inherited = state[:stack].each_with_object({}) { |(_, map), acc| acc.merge!(map) }
      state[:current] = { compatibility: inherited, text: +"" }
    end

    def update_stack(stack, level, title)
      stack.pop while stack.any? && stack.last.first >= level
      compat = heading_compat(title)
      stack << [level, compat] unless compat.empty?
    end

    def heading_compat(title)
      match = VERSION_HEADING.match(title)
      return {} unless match

      { match[1].downcase => ">= #{match[2]}" }
    end

    def apply_marker(compatibility, line)
      match = MARKER.match(line)
      return unless match

      compatibility[match[1].downcase] = match[2].strip
    end
  end

  # A version-gated API used in a file (or version-marked skill section) must
  # be covered by a declared floor. Only contradictions are rejected.
  class FrameworkIntroducedCheck
    FRONTMATTER = /\A---\n(.*?)\n---\n/m

    def initialize(root:, records:, scan_roots:)
      @root = root
      @records = records
      @scan_roots = scan_roots
    end

    def call
      @scan_roots.flat_map { |relative| scan_root(relative) }
    end

    private

    def scan_root(relative)
      path = File.join(@root, relative)
      return [] unless Dir.exist?(path)

      Dir[File.join(path, "**", "*.md")].flat_map { |file| check_file(file) }
    end

    def check_file(file)
      text = File.read(file, encoding: "UTF-8")
      relative = file.delete_prefix("#{@root}/")
      frontmatter_errors(relative, text) + section_errors(relative, text)
    end

    def frontmatter_errors(relative, text)
      compatibility = frontmatter_compatibility(text)
      return [] if compatibility.empty?

      check_scope(relative, text, compatibility)
    end

    def section_errors(relative, text)
      SectionCompatibility.sections(text).flat_map do |section|
        check_scope(relative, section[:text], section[:compatibility])
      end
    end

    def check_scope(relative, scope_text, compatibility)
      @records.filter_map do |id, record|
        contradiction(relative, id, record, scope_text, compatibility)
      end
    end

    def contradiction(relative, id, record, text, compatibility)
      return unless text.match?(Regexp.new(record.fetch("match")))

      framework = record.fetch("framework")
      requirement = compatibility[framework]
      return if requirement.nil? || floor_admits?(requirement, record.fetch("version"))

      "#{relative} declares #{framework} #{requirement.inspect} " \
        "but uses #{id}, introduced in #{record.fetch('version')}"
    end

    def floor_admits?(requirement, version)
      floor = RubyAgentSkills::VersionConstraint.minimum(requirement)
      !floor.nil? && floor >= Gem::Version.new(version)
    rescue RubyAgentSkills::VersionConstraint::InvalidRequirement
      false
    end

    def frontmatter_compatibility(text)
      match = FRONTMATTER.match(text)
      return {} unless match

      data = YAML.safe_load(match[1], permitted_classes: [], aliases: false)
      compatibility = data.is_a?(Hash) ? data["compatibility"] : nil
      compatibility.is_a?(Hash) ? compatibility : {}
    rescue Psych::Exception
      # validate_patterns.rb reports malformed frontmatter; this check declares no floor.
      {}
    end
  end

  class FrameworkDriftAudit
    def initialize(root:, registry_path:)
      @registry = FrameworkDriftRegistry.new(registry_path)
      @scanner = FrameworkDriftScanner.new(root: root, entries: @registry.entries,
                                           scan_roots: @registry.roots)
      @introduced = FrameworkIntroducedCheck.new(root: root, records: @registry.valid_introduced,
                                                 scan_roots: @registry.introduced_roots)
    end

    def errors
      @registry.validation_errors + @scanner.call + @introduced.call
    end

    def call
      findings = errors
      return success_message if findings.empty?

      findings.each { |error| warn "ERROR: #{error}" }
      abort "#{findings.length} framework drift finding(s)"
    end

    private

    def success_message
      roots = @registry.roots.length
      [
        "Framework drift audit passed: #{@registry.entries.length} registry entries",
        "and #{@registry.valid_introduced.length} introduced records",
        "scanned across #{roots} roots."
      ].join(" ")
    end
  end
end
