# frozen_string_literal: true

require "fileutils"
require "minitest/autorun"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/rails_app_eval"

# Lane C without a live agent. A scripted agent stands in for the claude CLI and a recording grader stands in
# for the booted suite, so these run everywhere and spend nothing. No test here calls the network. A live run is
# the operator's explicit act: `bin/rails-app-eval live --model M --max-budget-usd B DIR`.
class RailsAppEvalLiveLaneTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  EVALUATOR = RubyAgentSkills::RailsAppEval.new(root: File.join(ROOT, "benchmarks", "rails-app"))
  Run = RubyAgentSkills::RailsAppEval::ClaudeAgent::Run
  Result = RubyAgentSkills::RailsAppEval::Result
  Error = RubyAgentSkills::RailsAppEval::Error

  # Stands in for the claude CLI: runs the script against the workspace and reports a run that ended normally.
  class ScriptedAgent
    attr_reader :prompts

    def initialize(timed_out: false, &script)
      @script = script || ->(_workspace) {}
      @timed_out = timed_out
      @prompts = []
    end

    def run(workspace:, prompt:)
      @prompts << prompt
      @script.call(workspace)
      Run.new(timed_out: @timed_out, exit_code: @timed_out ? nil : 0,
              envelope: { "is_error" => false, "result" => "done" }, stderr: "")
    end
  end

  def recording_grader
    seen = []
    grader = lambda do |ticket, text|
      seen << [ticket.id, text]
      Result.new(ticket_id: ticket.id, outcome: :fail, reasons: ["recorded"], summary: nil)
    end
    [grader, seen]
  end

  def lane(agent, grader)
    RubyAgentSkills::RailsAppEval::LiveLane.new(evaluator: EVALUATOR, agent: agent, grader: grader)
  end

  def write_in(workspace, relative, text = "# probe\n")
    path = File.join(workspace, relative)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end

  def test_captures_the_agents_change_as_a_patch_and_grades_that_patch
    grader, seen = recording_grader
    agent = ScriptedAgent.new { |ws| write_in(ws, "app/controllers/live_probe.rb") }
    Dir.mktmpdir do |out|
      lane(agent, grader).run(out, ticket_ids: ["T1"])
      text = seen.first.last
      assert_includes text, "diff --git a/app/controllers/live_probe.rb b/app/controllers/live_probe.rb"
      assert_equal text, File.read(File.join(out, "T1.patch"))
    end
  end

  def test_ignored_output_the_agent_writes_is_not_a_change
    grader, seen = recording_grader
    agent = ScriptedAgent.new { |ws| write_in(ws, "log/development.log", "noise\n") }
    Dir.mktmpdir do |out|
      lane(agent, grader).run(out, ticket_ids: ["T1"])
      assert_nil seen.first.last, "a log file is gitignored, so the run changed nothing and is graded as the baseline"
      refute File.exist?(File.join(out, "T1.patch"))
    end
  end

  def test_records_the_agent_evidence_beside_the_patch
    grader, = recording_grader
    agent = ScriptedAgent.new(timed_out: true) { |ws| write_in(ws, "app/controllers/live_probe.rb") }
    Dir.mktmpdir do |out|
      lane(agent, grader).run(out, ticket_ids: ["T1"])
      evidence = JSON.parse(File.read(File.join(out, "T1.agent.json")))
      assert_equal true, evidence["timed_out"]
      assert_nil evidence["exit_code"]
    end
  end

  def test_the_prompt_carries_the_ticket_and_its_path_rules
    grader, = recording_grader
    agent = ScriptedAgent.new
    Dir.mktmpdir do |out|
      lane(agent, grader).run(out, ticket_ids: ["T4"])
      ticket = EVALUATOR.tickets.find { |t| t.id == "T4" }
      prompt = agent.prompts.first
      refute_empty ticket.forbidden_new_paths, "T4 must forbid new service objects, or the rule is untested"
      assert_includes prompt, ticket.prompt.strip
      (ticket.reserved_paths + ticket.forbidden_new_paths).each { |path| assert_includes prompt, path }
    end
  end

  def test_runs_only_the_selected_tickets_and_refuses_an_unknown_one
    grader, seen = recording_grader
    Dir.mktmpdir do |out|
      lane(ScriptedAgent.new, grader).run(out, ticket_ids: ["T2"])
      assert_equal ["T2"], seen.map(&:first)
      assert_raises(Error) { lane(ScriptedAgent.new, grader).run(out, ticket_ids: ["T9"]) }
    end
  end

  def test_the_real_policy_refuses_a_change_to_a_reserved_path_without_booting_the_suite
    agent = ScriptedAgent.new { |ws| write_in(ws, "test/test_helper.rb", "# edited by agent\n") }
    Dir.mktmpdir do |out|
      outcome = lane(agent, EVALUATOR.method(:grade).to_proc).run(out, ticket_ids: ["T1"]).first
      assert_equal :fail, outcome.result.outcome
      refute_empty outcome.result.reasons
    end
  end
end

class RailsAppEvalClaudeAgentTest < Minitest::Test
  Agent = RubyAgentSkills::RailsAppEval::ClaudeAgent
  Error = RubyAgentSkills::RailsAppEval::Error

  def test_refuses_to_start_without_an_explicit_model_or_a_positive_spend_cap
    assert_raises(Error) { Agent.new(model: "", max_budget_usd: 1.0) }
    assert_raises(Error) { Agent.new(model: "sonnet", max_budget_usd: 0) }
    assert_raises(Error) { Agent.new(model: "sonnet", max_budget_usd: nil) }
  end

  def test_the_command_names_the_model_the_spend_cap_and_the_confinement
    argv = Agent.new(model: "sonnet", max_budget_usd: 2).command_line
    assert_equal "sonnet", argv[argv.index("--model") + 1]
    assert_equal "2.00", argv[argv.index("--max-budget-usd") + 1]
    assert_includes argv, "--restricted"
    assert_equal "", argv[argv.index("--setting-sources") + 1]
  end

  def test_parses_the_envelope_the_cli_prints_and_reports_its_exit_code
    Dir.mktmpdir do |dir|
      bin = write_script(dir, "fake-claude", "cat >/dev/null\necho '{\"is_error\":false,\"result\":\"ok\"}'\nexit 0\n")
      run = Agent.new(model: "sonnet", max_budget_usd: 1, claude_bin: bin, timeout_seconds: 20).run(workspace: dir, prompt: "x")
      refute run.timed_out
      assert_equal 0, run.exit_code
      assert_equal "ok", run.envelope["result"]
    end
  end

  def test_kills_a_run_that_exceeds_its_time_limit_and_its_children_with_it
    Dir.mktmpdir do |dir|
      bin = write_script(dir, "slow-claude", "cat >/dev/null\nsleep 30\n")
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      run = Agent.new(model: "sonnet", max_budget_usd: 1, claude_bin: bin, timeout_seconds: 1).run(workspace: dir, prompt: "x")
      assert run.timed_out
      assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, :<, 15
    end
  end

  private

  def write_script(dir, name, body)
    path = File.join(dir, name)
    File.write(path, "#!/bin/sh\n#{body}")
    File.chmod(0o755, path)
    path
  end
end
