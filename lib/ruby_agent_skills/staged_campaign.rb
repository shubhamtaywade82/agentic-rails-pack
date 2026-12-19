# frozen_string_literal: true

require "json"
require "open3"
require "tmpdir"
require "yaml"

require_relative "staged_campaign/ticket_session"

module RubyAgentSkills
  # The staged campaign loop (RFC 0001 Phase 4): run every evaluation's
  # tickets as fresh sessions through TicketSession, then grade each
  # evaluation's final workspace with the campaign verifier and report.
  class StagedCampaign
    def initialize(root, options)
      @root = root
      @options = options
      @recordings_root = options[:recordings_dir] || File.join(root, "agent-recordings")
      @failures = []
    end

    def run(campaign)
      report = { "campaign" => campaign.fetch("id"),
                 "mode" => @options[:capture_set] ? "capture" : "replay",
                 "evaluations" => [] }
      campaign.fetch("evaluations").each do |eval_id|
        report["evaluations"] << run_evaluation(campaign, eval_id)
      end
      report["overall"] = @failures.any? ? "failed" : "passed"
      report["failures"] = @failures
      write_report(report)
      abort("staged campaign failed") if @failures.any?
    end

    private

    def run_evaluation(campaign, eval_id)
      session_root = File.join(Dir.mktmpdir("staged-eval"), eval_id.to_s)
      runner = TicketSession.new(@root, @options, @recordings_root)
      sessions = sessions_for(campaign, eval_id, runner, session_root)
      ok, checks = grade(campaign, eval_id, sessions.last, session_root)
      @failures << "#{eval_id}: verifier reported failure" unless ok
      { "evaluation" => eval_id, "tickets" => sessions.map { |s| s }, "checks" => checks }
    end

    def sessions_for(campaign, eval_id, runner, session_root)
      fixture = fixture_for(campaign, eval_id)
      previous = nil
      tickets_for(campaign, eval_id).each_with_index.map do |ticket, index|
        session = File.join(session_root, "session-#{index + 1}")
        runner.run(ticket, session, session_root, previous || fixture)
        previous = session
      end
    end

    def fixture_for(campaign, eval_id)
      fixture = File.join(@root, campaign.fetch("fixture_root"), eval_id.to_s)
      abort("missing fixture #{fixture}") unless File.directory?(fixture)
      fixture
    end

    def tickets_for(campaign, eval_id)
      ticket_list = Array(campaign.fetch("tickets", {}).fetch(eval_id.to_s, []))
      abort("#{eval_id} has no tickets") if ticket_list.empty?
      ticket_list
    end

    def grade(campaign, eval_id, final, session_root)
      result_path = File.join(session_root, "verification.json")
      env = { "RUBY_AGENT_EVAL_ROOT" => @root,
              "RUBY_AGENT_EVAL_FILE" => eval_path(eval_id),
              "RUBY_AGENT_EVAL_RESULT_FILE" => result_path }
      verifier = File.join(@root, campaign.fetch("verifier"))
      _out, _err, status = Open3.capture3(env, RbConfig.ruby, verifier, chdir: final)
      checks = JSON.parse(File.read(result_path, encoding: "UTF-8")).fetch("checks")
      [status.success?, checks]
    end

    def eval_path(eval_id)
      path = Dir[File.join(@root, "evals", "staged", "*.yml")].find do |candidate|
        eval_entry_id(candidate) == eval_id.to_s
      end
      abort("no public evaluation for #{eval_id}") unless path
      path
    end

    def eval_entry_id(candidate)
      data = YAML.safe_load(
        File.read(candidate, encoding: "UTF-8"), permitted_classes: [], aliases: false
      )
      data["id"].to_s
    end

    def write_report(report)
      run_root = Dir.mktmpdir("staged-campaign")
      report_path = File.join(run_root, "campaign.json")
      File.write(report_path, "#{JSON.pretty_generate(report)}\n", encoding: "UTF-8")
      puts(JSON.pretty_generate(report))
      puts("report: #{report_path}")
    end
  end
end
