# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"
require "tmpdir"

module HeadlessAdapterFixture
  DECISION = {
    "primary_skill" => "rails-authentication",
    "secondary_skills" => ["rails-security"],
    "reason" => "password recovery owns authentication",
  }.freeze
  ADAPTERS = {
    cursor: %w[coding-agent-cursor routing-agent-cursor CURSOR_AGENT_MODEL
               CURSOR_AGENT_BIN],
    antigravity: %w[coding-agent-antigravity routing-agent-antigravity AGY_MODEL AGY_BIN],
    opencode: %w[coding-agent-opencode routing-agent-opencode OPENCODE_MODEL OPENCODE_BIN],
  }.freeze

  OPT_IN = { "RUBY_AGENT_UNSANDBOXED_CODING" => "1" }.freeze

  def run_adapter(dir, provider, kind, **options)
    coding, routing, model_env, bin_env = ADAPTERS.fetch(provider)
    script = kind == :coding ? coding : routing
    run_env = environment(dir, model_env, bin_env, script, options.fetch(:model, "test-model"))
    run_env["FAKE_STDOUT"] = options[:stdout] if options[:stdout]
    run_env = run_env.merge(options.fetch(:env, {}))
    Open3.capture3(run_env, RbConfig.ruby, File.join(ROOT_DIR, "bin", script))
  end

  def environment(dir, model_env, bin_env, script, model)
    cli_env(dir, model_env, bin_env, script, model).merge(routing_env(dir))
  end

  def cli_env(dir, model_env, bin_env, script, model)
    {
      bin_env => fake_cli(dir),
      model_env => model,
      "FAKE_ARGV" => File.join(dir, "argv.json"),
      "FAKE_STDIN" => File.join(dir, "stdin.txt"),
      "FAKE_STDOUT" => fake_stdout(script),
      "RUBY_AGENT_WORKSPACE" => dir,
    }
  end

  def routing_env(dir)
    {
      "RUBY_AGENT_ROUTING_PROTOCOL_VERSION" => "1",
      "RUBY_AGENT_ROUTING_CASE_ID" => "case-1",
      "RUBY_AGENT_ROUTING_PROMPT_FILE" => write_file(dir, "prompt.txt", "Reset a password.\n"),
      "RUBY_AGENT_ROUTING_RESULT_FILE" => File.join(dir, "result.json"),
      "RUBY_AGENT_ROUTING_MANIFEST_FILE" => manifest_file(dir),
      "RUBY_AGENT_ROUTING_ROUTER_FILE" => write_file(dir, "router.md", "routing contract\n"),
      "RUBY_AGENT_CONTEXT_FILE" => write_file(dir, "context.md", "implement the task"),
    }
  end

  def manifest_file(dir)
    body = "skills:\n  rails-authentication: {}\n  rails-security: {}\n"
    write_file(dir, "manifest.yml", body)
  end

  def recorded(dir)
    argv = JSON.parse(File.read(File.join(dir, "argv.json"), encoding: "UTF-8"))
    stdin = File.read(File.join(dir, "stdin.txt"), encoding: "UTF-8")
    [argv, stdin]
  end

  def capture(provider, kind, stdout: nil, env: {})
    Dir.mktmpdir do |dir|
      out, err, status = run_adapter(dir, provider, kind, stdout:, env:)
      yield(dir, out, err, status)
    end
  end

  # The provider's print-mode envelope around one routing decision.
  def stdout_for(provider, decision)
    case provider
    when :cursor then cursor_stdout(decision)
    when :antigravity then JSON.generate("status" => "SUCCESS", "structured_output" => decision)
    when :opencode
      event = { "type" => "text", "part" => { "text" => JSON.generate(decision) } }
      "#{JSON.generate(event)}\n"
    end
  end

  def fake_stdout(script)
    decision = JSON.generate(DECISION)
    return cursor_stdout(DECISION) if script.end_with?("cursor")
    return antigravity_stdout if script.end_with?("antigravity")

    "#{JSON.generate('type' => 'text', 'part' => { 'text' => decision })}\n"
  end

  def cursor_stdout(decision)
    JSON.generate("type" => "result", "is_error" => false, "result" => JSON.generate(decision))
  end

  def antigravity_stdout
    JSON.generate("status" => "SUCCESS", "structured_output" => DECISION)
  end

  def fake_cli(dir)
    path = File.join(dir, "fake-cli")
    File.write(path, fake_cli_source)
    File.chmod(0o755, path)
    path
  end

  def fake_cli_source
    <<~RUBY
      #!/usr/bin/env ruby
      require "json"
      File.write(ENV.fetch("FAKE_ARGV"), JSON.generate(ARGV))
      File.write(ENV.fetch("FAKE_STDIN"), $stdin.read)
      print ENV.fetch("FAKE_STDOUT")
    RUBY
  end

  def write_file(dir, name, contents)
    path = File.join(dir, name)
    File.write(path, contents, encoding: "UTF-8")
    path
  end
end

RSpec.describe("HeadlessAgentAdapterSystem") do
  describe "HeadlessRoutingAdapterSystemTest" do
    include HeadlessAdapterFixture

    let(:malformed_decisions) do
      decision = HeadlessAdapterFixture::DECISION
      {
        "secondary_skills as a bare string" => decision.merge("secondary_skills" => "rails-security"),
        "missing reason" => decision.except("reason"),
        "blank reason" => decision.merge("reason" => "   "),
        "empty primary_skill" => decision.merge("primary_skill" => ""),
        "non-string primary_skill" => decision.merge("primary_skill" => 42),
        "non-string secondary entry" => decision.merge("secondary_skills" => [7]),
        "primary repeated as secondary" =>
          decision.merge("secondary_skills" => [decision.fetch("primary_skill")]),
        "unregistered secondary skill" => decision.merge("secondary_skills" => ["not-a-skill"]),
      }
    end

    it "each routing adapter requires a model" do
      HeadlessAdapterFixture::ADAPTERS.each_key do |provider|
        Dir.mktmpdir do |dir|
          _out, err, status = run_adapter(dir, provider, :routing, model: nil)

          expect(status).not_to(be_success)
          expect(err).to(include("must be set"))
          expect(File.file?(File.join(dir, "argv.json"))).to(be(false))
        end
      end
    end

    it "each routing adapter writes the normalized result" do
      HeadlessAdapterFixture::ADAPTERS.each_key do |provider|
        capture(provider, :routing) do |dir, _out, err, status|
          result = JSON.parse(File.read(File.join(dir, "result.json"), encoding: "UTF-8"))

          expect(status).to(be_success, err)
          expect(result.dig("metadata", "provider")).to(eq(provider.to_s))
          expect(result.fetch("primary_skill")).to(eq(HeadlessAdapterFixture::DECISION["primary_skill"]))
        end
      end
    end

    it "cursor routing rejects an unknown skill" do
      decision = HeadlessAdapterFixture::DECISION.merge("primary_skill" => "not-a-skill")
      capture(:cursor, :routing, stdout: cursor_stdout(decision)) do |_dir, _out, err, status|
        expect(status).not_to(be_success)
        expect(err).to(include("primary_skill must be registered"))
      end
    end

    it "cursor routing stays in ask mode" do
      capture(:cursor, :routing) do |dir, _out, err, status|
        argv, stdin = recorded(dir)

        expect(status).to(be_success, err)
        expect(argv).to(include("ask"))
        expect(stdin).to(include("Task:"))
      end
    end

    it "antigravity routing disables skill expansion" do
      capture(:antigravity, :routing) do |dir, _out, _err, status|
        argv, = recorded(dir)

        expect(status).to(be_success)
        expect(argv).to(include("--disable-slash-commands"))
        expect(argv).not_to(include("--dangerously-skip-permissions"))
      end
    end

    it "opencode routing does not auto approve tools" do
      capture(:opencode, :routing) do |dir, _out, _err, status|
        argv, = recorded(dir)

        expect(status).to(be_success)
        expect(argv).to(include("--standalone"))
        expect(argv).not_to(include("--auto"))
      end
    end

    it "every provider rejects malformed routing responses" do
      HeadlessAdapterFixture::ADAPTERS.each_key do |provider|
        malformed_decisions.each do |label, decision|
          stdout = stdout_for(provider, decision)
          capture(provider, :routing, stdout:) do |dir, _out, _err, status|
            expect(status).not_to(be_success, "#{provider} accepted #{label}")
            expect(File.file?(File.join(dir, "result.json")))
              .to(be(false), "#{provider} wrote a result: #{label}")
          end
        end
      end
    end
  end

  describe "HeadlessCodingAdapterSystemTest" do
    include HeadlessAdapterFixture

    it "each coding adapter refuses to start without the opt in" do
      HeadlessAdapterFixture::ADAPTERS.each_key do |provider|
        capture(provider, :coding) do |dir, _out, err, status|
          expect(status).not_to(be_success)
          expect(err).to(include("RUBY_AGENT_UNSANDBOXED_CODING=1"))
          expect(File.file?(File.join(dir, "argv.json")))
            .to(be(false), "#{provider} started its CLI without the opt-in")
        end
      end
    end

    it "coding opt in must be exactly one" do
      ["true", "0", "yes", ""].each do |value|
        env = { "RUBY_AGENT_UNSANDBOXED_CODING" => value }
        capture(:cursor, :coding, env:) do |dir, _out, _err, status|
          expect(status).not_to(be_success, "accepted opt-in value #{value.inspect}")
          expect(File.file?(File.join(dir, "argv.json"))).to(be(false))
        end
      end
    end

    it "cursor coding forces edits in the workspace" do
      capture(:cursor, :coding, env: HeadlessAdapterFixture::OPT_IN) do |dir, _out, err, status|
        argv, stdin = recorded(dir)

        expect(status).to(be_success, err)
        expect(argv).to(include("--force"))
        expect(stdin).to(eq("implement the task"))
      end
    end

    it "antigravity coding accepts edits without skill expansion" do
      capture(:antigravity, :coding, env: HeadlessAdapterFixture::OPT_IN) do |dir, _out, _err, status|
        argv, = recorded(dir)

        expect(status).to(be_success)
        expect(argv).to(include("accept-edits"))
        expect(argv).to(include("--disable-slash-commands"))
      end
    end

    it "opencode coding auto approves inside a private server" do
      capture(:opencode, :coding, env: HeadlessAdapterFixture::OPT_IN) do |dir, _out, _err, status|
        argv, = recorded(dir)

        expect(status).to(be_success)
        expect(argv).to(include("--auto"))
        expect(argv).to(include("--standalone"))
      end
    end
  end
end
