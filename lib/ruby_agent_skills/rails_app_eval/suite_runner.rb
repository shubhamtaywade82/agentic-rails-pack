# frozen_string_literal: true

require "fileutils"
require "open3"
require "timeout"

module RubyAgentSkills
  class RailsAppEval
    # Grades one candidate in a scratch directory: copies the fixture, applies the patch with git,
    # installs the ticket's acceptance test, and runs the fixture's own suite. Each external command
    # is bounded by TIMEOUT_SECONDS and runs in its own process group, so a hung run dies whole.
    class SuiteRunner
      TIMEOUT_SECONDS = 300
      SUMMARY = /(\d+) runs?, (\d+) assertions?, (\d+) failures?, (\d+) errors?, (\d+) skips?/
      SUMMARY_TAIL_LINES = 8

      def initialize(fixture_root)
        @fixture_root = fixture_root
      end

      # A nil patch grades the untouched fixture (the negative control).
      def grade(dir, ticket, patch_text)
        work = File.join(dir, "app")
        prepare(work)
        error = patch_text && apply_error(dir, work, patch_text)
        return refusal(ticket, error) if error

        install_acceptance_test(ticket, work)
        run_suite(ticket, work)
      end

      private

      def prepare(work)
        FileUtils.cp_r(File.join(@fixture_root, "."), work)
        # log/ and tmp/ are git-ignored, so a fresh checkout has none; Rails needs them to boot.
        FileUtils.mkdir_p(%w[log tmp].map { |sub| File.join(work, sub) })
      end

      # Returns the reason the patch does not apply, or nil when it applies.
      def apply_error(dir, work, patch_text)
        patch_file = File.join(dir, "candidate.patch")
        File.write(patch_file, patch_text)
        output, status = Open3.capture2e("git", "apply", "--whitespace=nowarn", patch_file,
                                         chdir: work)
        "patch does not apply: #{output.strip}" unless status.success?
      end

      def refusal(ticket, error)
        Result.new(ticket_id: ticket.id, outcome: :fail, reasons: [error], summary: nil)
      end

      def install_acceptance_test(ticket, work)
        destination = File.join(work, "test", "acceptance", File.basename(ticket.acceptance_test))
        FileUtils.mkdir_p(File.dirname(destination))
        FileUtils.cp(ticket.acceptance_test, destination)
      end

      def run_suite(ticket, work)
        output, passed = run_command(["bin/rails", "test"], work)
        runs, failures, errors = counts(output)
        reasons = verdict_reasons(passed, runs, failures, errors)
        Result.new(ticket_id: ticket.id, outcome: reasons.empty? ? :pass : :fail, reasons: reasons,
                   summary: output.lines.last(SUMMARY_TAIL_LINES).join)
      end

      # Returns [runs, failures, errors] from the last summary line, or zeros when there is none.
      def counts(output)
        match = output.scan(SUMMARY).last
        return [0, 0, 0] unless match

        [match[0].to_i, match[2].to_i, match[3].to_i]
      end

      def verdict_reasons(passed, runs, failures, errors)
        reasons = []
        reasons << "the test suite timed out or exited non-zero" unless passed
        reasons << "no test ran, so nothing was verified" if runs.zero?
        if failures.positive? || errors.positive?
          reasons << "#{failures} failure(s) and #{errors} error(s)"
        end
        reasons
      end

      # Returns [output, succeeded]. A run that exceeds the budget is killed as a process group.
      def run_command(argv, chdir)
        Open3.popen2e(*argv, chdir: chdir, pgroup: true) do |stdin, output, wait|
          stdin.close
          Timeout.timeout(TIMEOUT_SECONDS) { [output.read, wait.value.success?] }
        rescue Timeout::Error
          kill_group(wait.pid)
          ["timed out after #{TIMEOUT_SECONDS}s", false]
        end
      end

      def kill_group(pid)
        Process.kill("KILL", -pid)
      rescue Errno::ESRCH
        nil
      end
    end
  end
end
