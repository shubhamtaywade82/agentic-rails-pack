# frozen_string_literal: true

require "tmpdir"
require "yaml"
require_relative "rails_app_eval/patch_policy"
require_relative "rails_app_eval/suite_runner"
require_relative "rails_app_eval/claude_agent"
require_relative "rails_app_eval/live_lane"

module RubyAgentSkills
  # Grades a candidate patch against the bootable Rails API fixture in benchmarks/rails-app.
  #
  # The grader trusts no claim the patch makes about itself. A ticket passes only when:
  #   1. the patch parses, and every path it touches is relative and stays inside the fixture;
  #   2. it touches no reserved path (the ticket's acceptance test directory and the shared helper);
  #   3. it adds no new file under a directory the ticket forbids (for example app/services/);
  #   4. it applies with `git apply` to a fresh copy of the untouched fixture;
  #   5. the fixture's own test suite, with the ticket's acceptance test added, runs at least one
  #      test and reports no failures and no errors.
  #
  # A run with no patch is the negative control: the untouched fixture must fail every ticket.
  class RailsAppEval
    class Error < StandardError; end

    # The reason fragment the mutant-refusal expectation looks for: the forbidden service directory.
    FORBIDDEN_HINT = "app/services/"

    DEFAULT_ROOT = File.expand_path("../../benchmarks/rails-app", __dir__)
    REQUIRED_KEYS = %w[
      id title prompt acceptance_test reference_patch reserved_paths forbidden_new_paths
    ].freeze

    Ticket = Struct.new(:id, :title, :prompt, :acceptance_test, :reference_patch, :mutant_patch,
                        :reserved_paths, :forbidden_new_paths, keyword_init: true)
    Result = Struct.new(:ticket_id, :outcome, :reasons, :summary, keyword_init: true)

    attr_reader :root

    def initialize(root: DEFAULT_ROOT)
      @root = File.expand_path(root)
    end

    def fixture_root
      File.join(root, "fixture")
    end

    # Fails closed: a root with no fixture, or with no tickets, must never grade as an empty pass.
    def tickets
      unless File.directory?(fixture_root)
        raise Error, "#{fixture_root} is not a directory: a benchmark root needs fixture/ and tickets/"
      end

      paths = Dir[File.join(root, "tickets", "T*.yml")].sort
      raise Error, "no tickets under #{root}/tickets: an empty benchmark proves nothing" if paths.empty?

      paths.map { |path| load_ticket(path) }
    end

    # Returns the reasons a patch is refused before any test runs; an empty list means allowed.
    def policy_reasons(ticket, patch_text)
      PatchPolicy.new(ticket).reasons(patch_text)
    end

    # Grades one candidate. A nil patch grades the untouched fixture (the negative control).
    # `enforce_policy: false` is diagnostic only: it shows whether a refused patch passes the tests.
    def grade(ticket, patch_text, enforce_policy: true)
      reasons = patch_text && enforce_policy ? policy_reasons(ticket, patch_text) : []
      return refused(ticket, reasons) if reasons.any?

      Dir.mktmpdir("rails-app-eval-") do |dir|
        SuiteRunner.new(fixture_root).grade(dir, ticket, patch_text)
      end
    end

    # Lane A: the negative and positive controls for every ticket.
    def reference_lane
      tickets.map do |ticket|
        expectations = reference_expectations(ticket)
        { ticket: ticket.id, expectations: expectations, passed: expectations.values.all? }
      end
    end

    # Lane B: grades agent-produced patches stored as DIR/<ticket id>.patch.
    # A missing patch is not_run, never a pass.
    def recorded_lane(dir)
      tickets.map do |ticket|
        path = File.join(dir, "#{ticket.id}.patch")
        next not_run(ticket, path) unless File.file?(path)

        grade(ticket, File.read(path))
      end
    end

    private

    def reference_expectations(ticket)
      expectations = {
        "baseline_fails" => grade(ticket, nil).outcome == :fail,
        "reference_passes" => grade(ticket, File.read(ticket.reference_patch)).outcome == :pass
      }
      return expectations unless ticket.mutant_patch

      expectations.merge(mutant_expectations(ticket))
    end

    def mutant_expectations(ticket)
      text = File.read(ticket.mutant_patch)
      refused = grade(ticket, text)
      names_forbidden = refused.reasons.any? { |reason| reason.include?(FORBIDDEN_HINT) }
      {
        "mutant_passes_tests_without_policy" =>
          grade(ticket, text, enforce_policy: false).outcome == :pass,
        "mutant_refused_by_policy" => refused.outcome == :fail && names_forbidden
      }
    end

    def refused(ticket, reasons)
      Result.new(ticket_id: ticket.id, outcome: :fail, reasons: reasons, summary: nil)
    end

    def not_run(ticket, path)
      Result.new(ticket_id: ticket.id, outcome: :not_run, reasons: ["no recorded patch at #{path}"])
    end

    def load_ticket(path)
      raw = YAML.safe_load(File.read(path, encoding: "UTF-8"),
                           permitted_classes: [], aliases: false)
      missing = REQUIRED_KEYS.reject { |key| raw.key?(key) }
      raise Error, "#{path} is missing #{missing.join(', ')}" unless missing.empty?

      ticket = build_ticket(raw)
      ensure_files_exist(path, ticket)
      ticket
    end

    def build_ticket(raw)
      Ticket.new(
        id: raw.fetch("id"), title: raw.fetch("title"), prompt: raw.fetch("prompt"),
        acceptance_test: resolve(raw.fetch("acceptance_test")),
        reference_patch: resolve(raw.fetch("reference_patch")),
        mutant_patch: raw["mutant_patch"] && resolve(raw["mutant_patch"]),
        reserved_paths: Array(raw.fetch("reserved_paths")),
        forbidden_new_paths: Array(raw.fetch("forbidden_new_paths"))
      )
    end

    def ensure_files_exist(path, ticket)
      [ticket.acceptance_test, ticket.reference_patch, ticket.mutant_patch].compact.each do |file|
        raise Error, "#{path} points at a missing file: #{file}" unless File.file?(file)
      end
    end

    def resolve(relative)
      File.join(root, relative)
    end
  end
end
