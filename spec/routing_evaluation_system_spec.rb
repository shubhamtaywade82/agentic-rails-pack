# frozen_string_literal: true

require "json"
require "open3"
require "tmpdir"
require "socket"
require "yaml"

RSpec.describe("RoutingEvaluationSystem") do
  describe "RoutingEvaluationSystemTest" do
    def valid_routing_case?(entry)
      entry.fetch("primary_skills").length == 1 &&
        entry.fetch("secondary_skills").none?(entry.fetch("primary_skills").first)
    end

    it "routing evaluation case file is valid" do
      data = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "router", "ROUTING_CASES.yml"), encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      )

      cases = Array(data.fetch("cases"))
      expect(cases.length).to(eq(50))
      expect(cases).to(all(satisfy { |entry| valid_routing_case?(entry) }))
    end

    it "AI code review routes to review orchestrator" do
      data = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "router", "ROUTING_CASES.yml"), encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      )
      review_case = Array(data.fetch("cases")).find do |entry|
        entry.fetch("id") == "ai-code-review-generated-change"
      end

      expect(review_case).not_to(be_nil)
      expect(review_case.fetch("primary_skills")).to(eq(["ai-code-review"]))
      expect(review_case.fetch("secondary_skills")).to(include("change-review"))
      expect(review_case.fetch("secondary_skills")).to(include("rails-test-engineering"))
      expect(review_case.fetch("secondary_skills")).to(include("stack-minimality-review"))
      expect(review_case.fetch("prompt")).to(include("AI-generated"))
    end

    it "regexp extraction case has the correct owner" do
      data = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "router", "ROUTING_CASES.yml"), encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      )
      regexp_case = Array(data.fetch("cases")).find do |entry|
        entry.fetch("id") == "ruby-regexp-extraction-contract"
      end

      expect(regexp_case).not_to(be_nil)
      expect(regexp_case.fetch("primary_skills")).to(eq(["ruby-data-types"]))
      expect(regexp_case.fetch("secondary_skills")).to(eq(%w[ruby-core ruby-tdd-refactoring]))
      expect(regexp_case.fetch("prompt")).to(include("partial matches"))
    end

    it "routing evaluator produces measurement" do
      Dir.mktmpdir("routing-eval") do |dir|
        command = "ruby -rjson -e 'case_file=ENV.fetch(%q[RUBY_AGENT_ROUTING_CASE_FILE]); " \
                  "abort(%q[gold labels leaked]) if File.read(case_file).include?(%q[primary_skills]); " \
                  "result=ENV.fetch(%q[RUBY_AGENT_ROUTING_RESULT_FILE]); " \
                  "File.write(result, JSON.generate({protocol_version:1," \
                  "case_id:ENV.fetch(%q[RUBY_AGENT_ROUTING_CASE_ID])," \
                  "primary_skill:%q[rails-authentication]," \
                  "secondary_skills:[%q[rails-security],%q[rails-test-engineering]]," \
                  "reason:%q[Authentication owns the identity lifecycle.]}))'"

        stdout, stderr, status = Open3.capture3(
          RbConfig.ruby,
          File.join(ROOT_DIR, "bin", "routing-eval"),
          "--command", command,
          "--case", "password-recovery-not-authorization",
          "--output", File.join(dir, "campaign.json"),
          chdir: ROOT_DIR
        )

        expect(status).to(be_success, "#{stdout}\n#{stderr}")

        campaign = JSON.parse(File.read(File.join(dir, "campaign.json"), encoding: "UTF-8"))

        expect(campaign.fetch("complete")).to(be(true))
        expect(campaign.fetch("metrics").fetch("primary_accuracy"))
          .to(be_within(0.0001).of(1.0))
        expect(campaign.fetch("metrics").fetch("secondary_recall"))
          .to(be_within(0.0001).of(1.0))
        expect(campaign.fetch("requested_repetitions")).to(eq(3))
        expect(campaign.fetch("completed_runs")).to(eq(3))
        expect(campaign.fetch("confusion_matrix").fetch("rails-authentication")
                      .fetch("rails-authentication")).to(eq(3))
      end
    end

    it "manifest registers routing contract" do
      manifest = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "skill-manifest.yml"), encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      )

      routing = manifest.fetch("routing")

      expect(routing.fetch("contract")).to(eq("router/ROUTING.md"))
      expect(routing.fetch("cases")).to(eq("router/ROUTING_CASES.yml"))
      expect(routing.fetch("audit")).to(eq("scripts/audit_skill_routing.rb"))
      expect(routing.fetch("result_schema")).to(eq("docs/ROUTING_EVAL_RESULT_SCHEMA.md"))
      expect(routing.fetch("evaluation_runner")).to(eq("bin/routing-eval"))
      expect(routing.fetch("campaign_manifest")).to(eq("router/ROUTING_CAMPAIGN.yml"))
      expect(routing.fetch("ollama_adapter")).to(eq("bin/routing-agent-ollama"))
      expect(routing.fetch("cursor_adapter")).to(eq("bin/routing-agent-cursor"))
      expect(routing.fetch("antigravity_adapter")).to(eq("bin/routing-agent-antigravity"))
      expect(routing.fetch("opencode_adapter")).to(eq("bin/routing-agent-opencode"))
      expect(routing.fetch("campaign_runner")).to(eq("bin/routing-campaign"))
      expect(routing.fetch("campaign_analyzer")).to(eq("bin/routing-analyze"))
      expect(routing.fetch("remediation_policy")).to(eq("router/ROUTING_REMEDIATION.yml"))
      expect(routing.fetch("remediation_comparator")).to(eq("bin/routing-compare"))
      expect(routing.fetch("experiment_runner")).to(eq("bin/routing-experiment"))
      expect(routing.fetch("evidence_packager")).to(eq("bin/routing-evidence"))
      expect(routing.fetch("evidence_schema")).to(eq("docs/ROUTING_EVIDENCE_SCHEMA.md"))
    end

    it "validator executes this system test" do
      validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

      expect(validator).to(include("test/routing_evaluation_system_test.rb"))
    end
  end

  describe "RoutingCampaignContractSystemTest" do
    it "campaign manifest is three-repetition and external hidden case safe" do
      campaign = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "router", "ROUTING_CAMPAIGN.yml"), encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      )

      expect(campaign.fetch("id")).to(eq("skill-routing-public-v1"))
      expect(campaign.fetch("execution").fetch("repetitions")).to(eq(3))
      expect(campaign.fetch("execution").fetch("fresh_workspace_per_run")).to(be(true))
      expect(campaign.fetch("controls").fetch("hidden_cases")).to(eq("external-only"))
    end
  end

  describe "OllamaRoutingAgentSystemTest" do
    it "ollama adapter normalizes model output" do
      server = TCPServer.new("127.0.0.1", 0)
      port = server.addr[1]
      request_body = nil

      # A local HTTP server thread is required to exercise the CLI adapter over HTTP.
      # rubocop:disable-next ThreadSafety/NewThread
      server_thread = Thread.new do
        socket = server.accept
        request = +""
        request << socket.readpartial(16_384)
        header, body = request.split("\r\n\r\n", 2)
        content_length = header[/Content-Length:\s*(\d+)/i, 1].to_i
        body << socket.readpartial(16_384) while body.bytesize < content_length
        request_body = JSON.parse(body)

        response_body = JSON.generate(
          "message" => {
            "content" => JSON.generate(
              "primary_skill" => "rails-authentication",
              "secondary_skills" => ["rails-security"],
              "reason" => "The task concerns identity lifecycle.",
            ),
          },
        )

        socket.write(
          "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n" \
          "Content-Length: #{response_body.bytesize}\r\nConnection: close\r\n\r\n#{response_body}",
        )
        socket.close
      end

      Dir.mktmpdir("ollama-routing") do |dir|
        prompt_file = File.join(dir, "prompt.txt")
        result_file = File.join(dir, "result.json")
        File.write(prompt_file, "Implement password reset with replay protection.\n")

        env = {
          "RUBY_AGENT_ROUTING_PROTOCOL_VERSION" => "1",
          "RUBY_AGENT_ROUTING_CASE_ID" => "password-recovery-not-authorization",
          "RUBY_AGENT_ROUTING_PROMPT_FILE" => prompt_file,
          "RUBY_AGENT_ROUTING_RESULT_FILE" => result_file,
          "RUBY_AGENT_ROUTING_MANIFEST_FILE" => File.join(ROOT_DIR, "skill-manifest.yml"),
          "RUBY_AGENT_ROUTING_ROUTER_FILE" => File.join(ROOT_DIR, "router", "ROUTING.md"),
          "OLLAMA_URL" => "http://127.0.0.1:#{port}",
          "OLLAMA_MODEL" => "test-model",
        }

        _stdout, stderr, status = Open3.capture3(
          env,
          RbConfig.ruby,
          File.join(ROOT_DIR, "bin", "routing-agent-ollama"),
          chdir: ROOT_DIR,
        )

        expect(status).to(be_success, stderr)

        result = JSON.parse(File.read(result_file, encoding: "UTF-8"))

        expect(result.fetch("case_id")).to(eq("password-recovery-not-authorization"))
        expect(result.fetch("primary_skill")).to(eq("rails-authentication"))
        expect(result.fetch("secondary_skills")).to(eq(["rails-security"]))
        expect(request_body.fetch("model")).to(eq("test-model"))
        expect(request_body.fetch("stream")).to(be_falsey)
        expect(request_body.fetch("format")).to(eq("json"))
      end
    ensure
      server&.close
      server_thread&.join
    end
  end

  describe "ClaudeAdapterModelSystemTest" do
    # Benchmark evidence must name the model the operator chose; neither Claude
    # adapter may fall back to a built-in model id.
    it "claude adapters refuse to run without an explicit model" do
      Dir.mktmpdir do |dir|
        %w[RUBY_AGENT_CONTEXT_FILE RUBY_AGENT_ROUTING_PROMPT_FILE RUBY_AGENT_ROUTING_MANIFEST_FILE
           RUBY_AGENT_ROUTING_ROUTER_FILE].each do |key|
          File.write(File.join(dir, key),
                     "skills: {}\n")
        end
        env = Dir.children(dir).to_h { |key| [key, File.join(dir, key)] }
                 .merge("RUBY_AGENT_ROUTING_RESULT_FILE" => File.join(dir, "result.json"),
                        "RUBY_AGENT_ROUTING_CASE_ID" => "case", "CLAUDE_MODEL" => nil,
                        "CLAUDE_BIN" => File.join(dir, "missing-claude"))

        %w[coding-agent-claude routing-agent-claude].each do |adapter|
          _out, err, status = Open3.capture3(env, RbConfig.ruby,
                                             File.join(ROOT_DIR, "bin", adapter))

          expect(status).not_to(be_success,
                                "#{adapter} must fail without CLAUDE_MODEL")
          expect(err).to(include("CLAUDE_MODEL must be set"))
        end
      end
    end
  end
end
