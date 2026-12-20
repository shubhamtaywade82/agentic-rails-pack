# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe("RoutingCampaignResumeSystem") do
  let(:evaluator) { File.join(ROOT_DIR, "bin", "routing-eval") }
  let(:case_id) { "password-recovery-not-authorization" }

  def write_agent(dir, exit_on_run_two:)
    path = File.join(dir, exit_on_run_two ? "agent_interrupt.rb" : "agent_success.rb")
    code = <<~RUBY
      require "json"
      result = {
        "protocol_version" => 1,
        "case_id" => ENV.fetch("RUBY_AGENT_ROUTING_CASE_ID"),
        "primary_skill" => "rails-authentication",
        "secondary_skills" => ["rails-security", "rails-test-engineering"],
        "reason" => "Authentication owns password recovery; security and testing are dependent constraints."
      }
      File.write(ENV.fetch("RUBY_AGENT_ROUTING_RESULT_FILE"), JSON.generate(result))
      exit 1 if #{exit_on_run_two.inspect} && ENV.fetch("RUBY_AGENT_ROUTING_RUN_NUMBER") == "2"
    RUBY
    File.write(path, code, encoding: "UTF-8")
    path
  end

  def run_eval(agent_path, output, resume: false)
    command = "#{RbConfig.ruby} #{agent_path}"
    args = [
      RbConfig.ruby,
      evaluator,
      "--command", command,
      "--case", case_id,
      "--runs", "2",
      "--provider", "ollama",
      "--model", "test-model",
      "--model-version", "test-digest",
      "--tool-mode", "test",
      "--output", File.join(output, "campaign.json")
    ]
    args << "--resume" if resume

    Open3.capture3(*args, chdir: ROOT_DIR)
  end

  it "interrupted campaign can resume without rerunning completed runs" do
    Dir.mktmpdir("routing-resume") do |dir|
      interrupt_agent = write_agent(dir, exit_on_run_two: true)
      stdout, stderr, status = run_eval(interrupt_agent, dir)

      expect(status).not_to(be_success, "#{stdout}\n#{stderr}")
      checkpoint = JSON.parse(File.read(File.join(dir, "campaign.json"), encoding: "UTF-8"))

      expect(checkpoint.fetch("completed_runs")).to(eq(1))
      expect(checkpoint.fetch("complete")).to(be_falsey)
      expect(File.file?(File.join(dir, case_id, "run-1", "run.json"))).to(be(true))

      success_agent = write_agent(dir, exit_on_run_two: false)
      stdout, stderr, status = run_eval(success_agent, dir, resume: true)

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
      final_campaign = JSON.parse(File.read(File.join(dir, "campaign.json"), encoding: "UTF-8"))

      expect(final_campaign.fetch("completed_runs")).to(eq(2))
      expect(final_campaign.fetch("complete")).to(be_truthy)

      first_run = final_campaign.fetch("cases").fetch(case_id).fetch("runs").first
      second_run = final_campaign.fetch("cases").fetch(case_id).fetch("runs").last

      expect(first_run.fetch("resumed")).to(be_truthy)
      expect(second_run.key?("resumed")).to(be(false))
      expect(stdout).to(include("Resumed #{case_id} run 1"))
    end
  end

  it "resume rejects incompatible campaign configuration" do
    Dir.mktmpdir("routing-resume") do |dir|
      success_agent = write_agent(dir, exit_on_run_two: false)
      _stdout, _stderr, status = run_eval(success_agent, dir)

      expect(status).to(be_success)

      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        evaluator,
        "--command", "#{RbConfig.ruby} #{success_agent}",
        "--case", case_id,
        "--runs", "3",
        "--provider", "ollama",
        "--model", "test-model",
        "--model-version", "test-digest",
        "--tool-mode", "test",
        "--output", File.join(dir, "campaign.json"),
        "--resume",
        chdir: ROOT_DIR
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("repetition count mismatch"))
    end
  end

  it "resume rejects model version change" do
    Dir.mktmpdir("routing-resume") do |dir|
      success_agent = write_agent(dir, exit_on_run_two: false)
      _stdout, _stderr, status = run_eval(success_agent, dir)

      expect(status).to(be_success)

      _stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        evaluator,
        "--command", "#{RbConfig.ruby} #{success_agent}",
        "--case", case_id,
        "--runs", "2",
        "--provider", "ollama",
        "--model", "test-model",
        "--model-version", "different-digest",
        "--tool-mode", "test",
        "--output", File.join(dir, "campaign.json"),
        "--resume",
        chdir: ROOT_DIR
      )

      expect(status).not_to(be_success)
      expect(stderr).to(include("model version mismatch"))
    end
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/routing_campaign_resume_system_test.rb"))
  end
end
