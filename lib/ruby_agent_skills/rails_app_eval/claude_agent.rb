# frozen_string_literal: true

require "json"
require "open3"

module RubyAgentSkills
  class RailsAppEval
    # Drives the `claude` CLI headless inside one ticket's workspace. It is the only file that knows the CLI.
    #
    # --restricted removes every built-in tool that runs commands or code, so the agent can read and edit
    # files in its workspace and nothing else. --setting-sources "" keeps user, project and local settings
    # out of the run. The model and the spend cap have no defaults: a run must name both, so its evidence
    # records what was chosen. A run that exceeds its wall-clock limit is killed with its whole process
    # group, so no child keeps running after the lane has given up on it.
    class ClaudeAgent
      DEFAULT_TIMEOUT_SECONDS = 900

      # timed_out: the wall-clock limit killed the run. envelope: the parsed JSON result, or nil when the CLI
      # printed no JSON. Neither field is a verdict: the grader decides pass or fail.
      Run = Struct.new(:timed_out, :exit_code, :envelope, :stderr, keyword_init: true)

      attr_reader :model, :max_budget_usd, :timeout_seconds, :claude_bin

      def initialize(model:, max_budget_usd:, timeout_seconds: DEFAULT_TIMEOUT_SECONDS, claude_bin: "claude")
        @model = model.to_s.strip
        raise Error, "a live run needs an explicit model: pass --model with a claude CLI alias or full name" if @model.empty?
        unless max_budget_usd.is_a?(Numeric) && max_budget_usd.positive?
          raise Error, "a live run needs a positive spend cap: pass --max-budget-usd"
        end
        unless timeout_seconds.is_a?(Numeric) && timeout_seconds.positive?
          raise Error, "--timeout must be a positive number of seconds"
        end

        @max_budget_usd = max_budget_usd
        @timeout_seconds = timeout_seconds
        @claude_bin = claude_bin
      end

      def command_line
        [claude_bin, "--print", "--output-format", "json", "--model", model,
         "--permission-mode", "acceptEdits", "--restricted", "--setting-sources", "",
         "--max-budget-usd", format("%.2f", max_budget_usd)]
      end

      def run(workspace:, prompt:)
        stdout, stderr, timed_out, status = execute(workspace, prompt)
        Run.new(timed_out: timed_out, exit_code: status&.exitstatus, envelope: parse(stdout), stderr: stderr)
      end

      private

      def execute(workspace, prompt)
        Open3.popen3(*command_line, chdir: workspace, pgroup: true) do |stdin, stdout, stderr, waiter|
          out = Thread.new { stdout.read }
          err = Thread.new { stderr.read }
          feeder = Thread.new { feed(stdin, prompt) }
          timed_out = !waiter.join(timeout_seconds)
          kill_group(waiter.pid) if timed_out
          feeder.join
          [out.value, err.value, timed_out, waiter.value]
        end
      end

      def feed(stdin, prompt)
        stdin.write(prompt)
      rescue Errno::EPIPE
        nil
      ensure
        stdin.close unless stdin.closed?
      end

      def kill_group(pgid)
        Process.kill("KILL", -pgid)
      rescue Errno::ESRCH
        nil
      end

      def parse(stdout)
        JSON.parse(stdout.to_s.dup.force_encoding("UTF-8").scrub)
      rescue JSON::ParserError
        nil
      end
    end
  end
end
