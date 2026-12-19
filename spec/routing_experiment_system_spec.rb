# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"

RSpec.describe("RoutingExperimentSystem") do
  it "experiment keeps agent configuration fixed and detects improvement" do
    Dir.mktmpdir("routing-experiment") do |dir|
      baseline_router = File.join(dir, "baseline.md")
      candidate_router = File.join(dir, "candidate.md")
      output = File.join(dir, "output")

      File.write(baseline_router, "# Routing contract\nBASELINE\n")
      File.write(candidate_router, "# Routing contract\nCANDIDATE\n")

      agent_script = <<~RUBY.tr("\n", " ")
        router=ENV.fetch(%q[RUBY_AGENT_ROUTING_ROUTER_FILE]);
        result=ENV.fetch(%q[RUBY_AGENT_ROUTING_RESULT_FILE]);
        candidate=File.read(router).include?(%q[CANDIDATE]);
        case_id=ENV.fetch(%q[RUBY_AGENT_ROUTING_CASE_ID]);
        improved=(candidate && case_id == %q[password-recovery-not-authorization]);
        skill=improved ? %q[rails-authentication] : %q[rails-active-record];
        payload={protocol_version:1,case_id:case_id,primary_skill:skill,secondary_skills:[],reason:%q[test]};
        File.write(result, JSON.generate(payload))
      RUBY
      command = "ruby -rjson -e '#{agent_script.strip}'"

      stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "bin", "routing-experiment"),
        "--command", command,
        "--baseline-router", baseline_router,
        "--candidate-router", candidate_router,
        "--provider", "test",
        "--model", "test-model",
        "--tool-mode", "test",
        "--output", output,
        chdir: ROOT_DIR
      )

      expect(status).to(be_success, "#{stdout}\n#{stderr}")

      baseline = JSON.parse(File.read(File.join(output, "baseline.json"), encoding: "UTF-8"))
      candidate = JSON.parse(File.read(File.join(output, "candidate.json"), encoding: "UTF-8"))
      comparison = JSON.parse(File.read(File.join(output, "comparison.json"), encoding: "UTF-8"))
      evidence = JSON.parse(File.read(File.join(output, "evidence.json"), encoding: "UTF-8"))

      expect(baseline.fetch("metrics").fetch("primary_accuracy")).to(be < 1.0)
      cases = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "router", "ROUTING_CASES.yml"),
                  encoding: "UTF-8"), permitted_classes: [], aliases: false
      ).fetch("cases")
      correct = cases.count do |routing_case|
        answer = if routing_case.fetch("id") == "password-recovery-not-authorization"
                   "rails-authentication"
                 else
                   "rails-active-record"
                 end
        Array(routing_case.fetch("primary_skills")).include?(answer)
      end

      expect(candidate.fetch("metrics").fetch("primary_accuracy"))
        .to(be_within(0.0001).of(correct.fdiv(cases.length)))
      expect(comparison.fetch("gate").fetch("passed")).to(be(true))
      expect(baseline.fetch("agent").fetch("model")).to(eq("test-model"))
      expect(candidate.fetch("agent").fetch("model")).to(eq("test-model"))
      expect(baseline.fetch("routing_contract")).to(eq(File.expand_path(baseline_router)))
      expect(candidate.fetch("routing_contract")).to(eq(File.expand_path(candidate_router)))
      expect(evidence.fetch("gate").fetch("passed")).to(be(true))
      expect(evidence.fetch("compatibility").fetch("same_agent_configuration")).to(be(true))
      expect(evidence.fetch("comparison_provenance")).to(eq(comparison.fetch("provenance")))
    end
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/routing_experiment_system_test.rb"))
  end
end
