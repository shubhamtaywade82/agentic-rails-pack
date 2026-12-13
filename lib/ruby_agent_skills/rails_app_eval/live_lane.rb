# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "tmpdir"

module RubyAgentSkills
  class RailsAppEval
    # Lane C: an agent works each ticket inside a disposable copy of the fixture. The agent's change is captured
    # as a git diff and graded by the same grader lane B uses. Nothing the agent reports counts: its result
    # envelope is recorded as evidence only. A run that changes nothing is graded as the untouched fixture, so
    # it fails. The fixture's .gitignore keeps the agent's logs and test databases out of the diff.
    class LiveLane
      Outcome = Struct.new(:ticket_id, :agent, :patch_bytes, :result, keyword_init: true) do
        def to_h
          { ticket: ticket_id, agent: agent, patch_bytes: patch_bytes, outcome: result.outcome, reasons: result.reasons }
        end
      end

      GIT_IDENTITY = ["-c", "user.name=rails-app-eval", "-c", "user.email=rails-app-eval@localhost"].freeze

      def initialize(evaluator:, agent:, grader: nil)
        @evaluator = evaluator
        @agent = agent
        @grader = grader || ->(ticket, text) { evaluator.grade(ticket, text) }
      end

      # ticket_ids: nil or empty runs every ticket. An unknown id is refused, never skipped.
      def run(out_dir, ticket_ids: nil)
        FileUtils.mkdir_p(out_dir)
        selected(ticket_ids).map { |ticket| run_ticket(ticket, out_dir) }
      end

      def prompt_for(ticket)
        <<~PROMPT
          #{ticket.prompt.strip}

          The current directory is a Rails 8.1 API application. Change application code only.
          Do not edit or add files under these paths: #{list(ticket.reserved_paths)}.
          Do not add new files under these directories: #{list(ticket.forbidden_new_paths)}.
        PROMPT
      end

      private

      def selected(ticket_ids)
        tickets = @evaluator.tickets
        return tickets if ticket_ids.nil? || ticket_ids.empty?

        unknown = ticket_ids - tickets.map(&:id)
        raise Error, "unknown ticket(s): #{unknown.join(', ')}" unless unknown.empty?

        tickets.select { |ticket| ticket_ids.include?(ticket.id) }
      end

      def run_ticket(ticket, out_dir)
        Dir.mktmpdir("rails-app-live-") do |dir|
          workspace = File.join(dir, "fixture")
          prepare(workspace)
          run = @agent.run(workspace: workspace, prompt: prompt_for(ticket))
          patch = capture(workspace)
          record(out_dir, ticket.id, run, patch)
          result = @grader.call(ticket, patch.empty? ? nil : patch)
          Outcome.new(ticket_id: ticket.id, agent: agent_summary(run), patch_bytes: patch.bytesize, result: result)
        end
      end

      # A baseline commit makes the agent's change the only diff. The fixture's own .gitignore applies.
      def prepare(workspace)
        FileUtils.cp_r(@evaluator.fixture_root, workspace)
        git(workspace, "init", "-q")
        git(workspace, "add", "-A")
        git(workspace, *GIT_IDENTITY, "commit", "-q", "--allow-empty", "-m", "baseline")
      end

      def capture(workspace)
        git(workspace, "add", "-A")
        stdout, status = Open3.capture2("git", "diff", "--cached", "--binary", "HEAD", chdir: workspace)
        raise Error, "git diff failed in #{workspace}" unless status.success?

        stdout
      end

      def record(out_dir, id, run, patch)
        patch_path = File.join(out_dir, "#{id}.patch")
        patch.empty? ? FileUtils.rm_f(patch_path) : File.write(patch_path, patch)
        evidence = agent_summary(run).merge(envelope: run.envelope)
        File.write(File.join(out_dir, "#{id}.agent.json"), JSON.pretty_generate(evidence))
      end

      def agent_summary(run)
        { timed_out: run.timed_out, exit_code: run.exit_code,
          is_error: run.envelope.is_a?(Hash) ? run.envelope["is_error"] : nil }
      end

      def git(dir, *args)
        output, status = Open3.capture2e("git", *args, chdir: dir)
        raise Error, "git #{args.last} failed in #{dir}: #{output.strip}" unless status.success?

        output
      end

      def list(paths)
        paths.empty? ? "none" : paths.join(", ")
      end
    end
  end
end
