# frozen_string_literal: true

require "shellwords"
require "tmpdir"
require "yaml"
require_relative "../lib/ruby_agent_skills/eval_runner"

module EvalRunnerEncodingSupport
  FIXTURE = File.join(ROOT_DIR, "benchmarks", "rails", "fixtures", "action-cable-contract")
  TIMEOUT = 60

  # Appends a real UTF-8 em dash to a tracked file, exactly the byte
  # sequence (\xE2\x80\x94) that crashed the reported run.
  AGENT_COMMAND = "ruby -e 'File.write(\"lib/solution.rb\", " \
                  "File.read(\"lib/solution.rb\") + \"# note \\u2014 end\\n\")'"

  private

  def runner
    RubyAgentSkills::EvalRunner.new(root: ROOT_DIR)
  end

  def with_ascii_locale
    original = { "LANG" => ENV.fetch("LANG", nil), "LC_ALL" => ENV.fetch("LC_ALL", nil) }
    ENV["LANG"] = "C"
    ENV["LC_ALL"] = "C"
    yield
  ensure
    original.each { |key, value| ENV[key] = value }
  end

  def run_with_non_ascii_diff(output_path)
    with_ascii_locale do
      runner.run(
        id: "action-cable-contract",
        workspace: FIXTURE,
        agent_command: AGENT_COMMAND,
        verify_command: "ruby -e 'puts({\"checks\" => {}}.to_json)'",
        output: output_path,
        timeout: TIMEOUT,
      )
    end
  end

  def run_skills_enabled_compatibility(output_path)
    runner.run(
      id: "action-cable-contract",
      workspace: FIXTURE,
      agent_command: "ruby -e 'exit 0'",
      verify_command: "ruby -e 'puts({\"checks\" => {}}.to_json)'",
      output: output_path,
      timeout: TIMEOUT,
      skills_enabled: true,
    )
  end

  def run_with_timeout(output_path)
    runner.run(
      id: "action-cable-contract",
      workspace: FIXTURE,
      agent_command: "sleep 5",
      output: output_path,
      timeout: 1,
    )
  end

  def run_case(output_path, skills_enabled:, agent_command:)
    runner.run(
      id: "authorization-contract", workspace: FIXTURE,
      agent_command:,
      verify_command: %(ruby -e 'puts({"checks"=>{}}.to_json)'),
      output: output_path, timeout: TIMEOUT, skills_enabled:
    )
  end
end

# EvalRunner captures agent stdout/stderr and the post-run git diff via
# Open3, which tags the bytes with Encoding.default_external. A runner with
# no UTF-8 locale configured (US-ASCII, as in a bare container) then crashes
# JSON.pretty_generate the moment an agent's diff contains a non-ASCII byte
# (an em dash, a curly quote), even though the bytes are valid UTF-8.
#
# Also covers a bug that surfaced fixing the above: `stdout = +"", stderr =
# +"", status = nil, timed_out = false` is Ruby multiple assignment, so
# stdout silently became ["", "", nil, false] whenever the agent timed out
# (the only path that never reassigns it from out.read).
RSpec.describe("EvalRunnerEncodingSystem") do
  include EvalRunnerEncodingSupport

  describe "EvalRunnerEncodingSystemTest" do
    it "skills enabled result records runtime and compatibility evidence" do
      Dir.mktmpdir("eval-runner-compatibility") do |output_dir|
        output_path = File.join(output_dir, "result.json")
        result = run_skills_enabled_compatibility(output_path)

        expect(result.fetch("runtime_profile")).to(be_a(Hash))
        expect(result.fetch("compatibility")).to(be_a(Hash))
        statuses = %w[supported unspecified unknown conflict unsupported]
        expect(statuses).to(include(result.dig("compatibility", "status")))
      end
    end

    it "a non ascii diff does not crash result writing" do
      Dir.mktmpdir("eval-runner-encoding") do |output_dir|
        output_path = File.join(output_dir, "result.json")
        result = run_with_non_ascii_diff(output_path)
        diff = result.fetch("patch").fetch("diff")

        expect(diff).to(include("—"))
        expect(diff.encoding).to(eq(Encoding::UTF_8))
        expect(File.read(output_path, encoding: "UTF-8")).to(include("—"))
      end
    end

    it "a timed out agent still writes a valid string result" do
      Dir.mktmpdir("eval-runner-encoding") do |output_dir|
        output_path = File.join(output_dir, "result.json")
        agent = run_with_timeout(output_path).fetch("agent")

        expect(agent.fetch("timed_out")).to(be_truthy)
        expect(agent.fetch("stdout")).to(be_instance_of(String))
        expect(agent.fetch("stderr")).to(be_instance_of(String))
      end
    end

    it "validator registers this system test" do
      validate = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

      expect(validate).to(include("test/eval_runner_encoding_system_test.rb"))
    end
  end

  describe "EvalRunnerContextMetricsTest" do
    it "baseline context metrics report zero skills and unobserved unused" do
      Dir.mktmpdir("eval-ctx-base") do |dir|
        baseline = run_case(File.join(dir, "base.json"),
                            skills_enabled: false, agent_command: "ruby -e 'exit 0'")

        expect(baseline.dig("context_metrics", "skills_loaded")).to(eq(0))
        expect(baseline.dig("context_metrics", "tokens_loaded")).to(be > 0)
        expect(baseline.dig("context_metrics", "unused_context", "observed")).to(be_falsey)
      end
    end

    it "skills enabled context metrics record loaded and unused counts" do
      script = 'File.write(ENV.fetch("RUBY_AGENT_METADATA_FILE"), ' \
               "JSON.generate(used_skills: %w[rails-authorization], used_references: []))"
      agent = "ruby -rjson -e '#{script}'"
      Dir.mktmpdir("eval-ctx-skills") do |dir|
        metrics = run_case(File.join(dir, "skills.json"),
                           skills_enabled: true, agent_command: agent).fetch("context_metrics")

        expect(metrics.fetch("skills_loaded")).to(be >= 1)
        expect(metrics.dig("unused_context", "observed")).to(be_truthy)
        expect(metrics.dig("unused_context", "unused_references")).to(be >= 1)
      end
    end
  end
end
