#!/usr/bin/env ruby
# frozen_string_literal: true

require "open3"

module RuboCopTodoRatchet
  BASELINE_PATH = ".rubocop_todo.yml"
  SHA_PATTERN = /\A[0-9a-f]{40,64}\z/i

  class Audit
    def initialize(base_sha)
      @base_sha = base_sha
    end

    def run
      return reject("base commit SHA is required", 2) if @base_sha.to_s.empty?
      return skip if @base_sha.match?(/\A0{40}\z/)

      root, stderr, status = Open3.capture3("git", "rev-parse", "--show-toplevel")
      return reject("cannot locate Git repository: #{stderr.strip}", 2) unless status.success?

      # rubocop:disable-next ThreadSafety/DirChdir
      Dir.chdir(root.strip) { audit_baseline }
    end

    private

    # rubocop:disable-next Metrics/AbcSize
    def audit_baseline
      return reject("#{BASELINE_PATH} is missing", 2) unless File.file?(BASELINE_PATH)
      return reject("base ref must be a full commit SHA", 2) unless @base_sha.match?(SHA_PATTERN)

      _stdout, stderr, status = git("cat-file", "-e", "#{@base_sha}^{commit}")
      return reject("base commit is unavailable: #{stderr.strip}", 2) unless status.success?

      diff, stderr, status = git(
        "diff",
        "--no-ext-diff",
        "--unified=0",
        "#{@base_sha}...HEAD",
        "--",
        BASELINE_PATH,
      )
      return reject("cannot compare RuboCop baseline: #{stderr.strip}", 2) unless status.success?

      added_entries = added_configuration_lines(diff)
      return report_violation(added_entries) unless added_entries.empty?

      puts("RuboCop TODO ratchet passed: no configuration entries were added.")
      0
    end

    def git(*)
      Open3.capture3("git", *)
    end

    def added_configuration_lines(diff)
      diff.each_line.filter_map do |line|
        next unless line.start_with?("+") && !line.start_with?("+++")
        next if line.delete_prefix("+").strip.empty?
        next if line.delete_prefix("+").lstrip.start_with?("#")

        line.delete_prefix("+").rstrip
      end
    end

    def report_violation(entries)
      warn("RuboCop TODO ratchet violation: #{entries.length} configuration line(s) were added.")
      entries.each { |entry| warn("  + #{entry}") }
      warn("Resolve or remove existing offenses; do not expand or replace the baseline.")
      1
    end

    def reject(message, exit_code)
      warn("RuboCop TODO ratchet error: #{message}")
      exit_code
    end

    def skip
      puts("RuboCop TODO ratchet skipped: base commit is unavailable for this event.")
      0
    end
  end
end

if $PROGRAM_NAME == __FILE__
  exit RuboCopTodoRatchet::Audit.new(ARGV.first || ENV.fetch("RUBOCOP_TODO_BASE_REF",
                                                             nil)).run
end
