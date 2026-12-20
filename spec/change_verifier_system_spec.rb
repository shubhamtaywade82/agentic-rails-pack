# frozen_string_literal: true

require "open3"
require "tmpdir"
require "fileutils"
require "json"
require "rbconfig"
require "yaml"
require_relative "../lib/ruby_agent_skills/change_verifier"

# Scripted stand-in for CommandRunner: records every argv and answers from a
# table keyed by the executable name (the last matching entry wins).
class ScriptedRunner
  attr_reader :calls

  def initialize(responses = {})
    @responses = responses
    @calls = []
  end

  def call(argv, chdir:, timeout:)
    @calls << { argv:, chdir:, timeout: }
    key = @responses.keys.reverse.find { |name| argv.include?(name) }
    @responses.fetch(key) { ok }
  end

  def ok(stdout = "")
    RubyAgentSkills::ChangeVerifier::Result.new(status: :ran, exit_code: 0, stdout:, stderr: "",
                                                duration: 0.01, timed_out: false)
  end
end

module ChangeVerifierHelpers
  V = RubyAgentSkills::ChangeVerifier

  def result(exit_code:, stdout: "", stderr: "", timed_out: false)
    V::Result.new(status: :ran, exit_code:, stdout:, stderr:,
                  duration: 0.01, timed_out:)
  end

  def with_project(files = {})
    Dir.mktmpdir do |dir|
      files.each do |path, content|
        FileUtils.mkdir_p(File.dirname(File.join(dir, path)))
        File.write(File.join(dir, path), content)
      end
      yield(dir)
    end
  end

  def git(dir, *args)
    out, err, status = Open3.capture3("git", "-C", dir, *args)
    raise(StandardError, "git #{args.join(' ')} failed: #{err}") unless status.success?

    out
  end

  def init_repo(dir)
    git(dir, "init", "-q")
    git(dir, "config", "user.email", "test@example.com")
    git(dir, "config", "user.name", "Test")
    git(dir, "add", "-A")
    git(dir, "commit", "-q", "--allow-empty", "-m", "init")
  end

  def write(dir, path, content = "x\n")
    FileUtils.mkdir_p(File.dirname(File.join(dir, path)))
    File.write(File.join(dir, path), content)
  end

  def verify(dir, runner: ScriptedRunner.new, **)
    V.new(root: dir, runner:, path_lookup: ->(_name) { true }, **).call
  end
end

RSpec.describe("ChangeVerifier") do
  around do |example|
    if defined?(Bundler)
      Bundler.with_unbundled_env { example.run }
    else
      example.run
    end
  end

  describe "ChangeVerifierDetectionTest" do
    include ChangeVerifierHelpers

    it "classifies added modified untracked and deleted files from git" do
      with_project("app/models/a.rb" => "1", "app/models/gone.rb" => "1", "README.md" => "1") do |dir|
        init_repo(dir)
        write(dir, "app/models/a.rb", "2")
        write(dir, "app/models/new.rb")
        File.delete(File.join(dir, "app/models/gone.rb"))

        change = verify(dir, only: ["test_presence"]).fetch("change")

        expect(change.fetch("modified")).to(eq(["app/models/a.rb"]))
        expect(change.fetch("added")).to(eq(["app/models/new.rb"]))
        expect(change.fetch("deleted")).to(eq(["app/models/gone.rb"]))
      end
    end

    it "base ref includes committed branch changes" do
      with_project("app/models/a.rb" => "1") do |dir|
        init_repo(dir)
        git(dir, "checkout", "-q", "-b", "feature")
        write(dir, "app/models/b.rb")
        git(dir, "add", "-A")
        git(dir, "commit", "-q", "-m", "feature")
        base = git(dir, "rev-parse", "HEAD~1").strip

        without_base = verify(dir, only: ["test_presence"]).fetch("change")
        with_base = verify(dir, base:, only: ["test_presence"]).fetch("change")

        expect(without_base.fetch("added")).to(be_empty)
        expect(with_base.fetch("added")).to(eq(["app/models/b.rb"]))
        expect(with_base.fetch("source")).to(include(base))
      end
    end

    it "explicit files skip git detection" do
      with_project("app/models/a.rb" => "1") do |dir|
        report = verify(dir, files: ["./app/models/a.rb", "app/models/missing.rb"],
                             only: ["test_presence"])

        expect(report.dig("change", "source")).to(eq("explicit --files"))
        expect(report.dig("change", "modified")).to(eq(["app/models/a.rb"]))
        expect(report.dig("change", "deleted")).to(eq(["app/models/missing.rb"]))
        expect(report.dig("git", "available")).to(be_falsey)
      end
    end

    it "non git directory reports unavailable change source" do
      with_project("app/models/a.rb" => "1") do |dir|
        report = verify(dir, only: ["rubocop"])

        expect(report.dig("change", "source")).to(eq("unavailable"))
        expect(report.dig("checks", "rubocop", "status")).to(eq("not_applicable"))
      end
    end

    it "contract pointers name only skills that exist in the pack" do
      pointed = RubyAgentSkills::ChangeVerifier::CONTRACT_POINTERS.map(&:last).uniq
      manifest_skills = Dir[File.join(ROOT_DIR, "skills", "*", "SKILL.md")].map do |path|
        File.basename(File.dirname(path))
      end

      expect(pointed - manifest_skills).to(be_empty)
    end

    it "contract pointers map changed paths to owning skills" do
      with_project("db/migrate/20240101000000_x.rb" => "1",
                   "app/controllers/a_controller.rb" => "1") do |dir|
        report = verify(dir,
                        files: %w[db/migrate/20240101000000_x.rb app/controllers/a_controller.rb], only: [])
        skills = report.fetch("contract_pointers").map { |entry| entry.fetch("skill") }

        expect(skills).to(eq(%w[rails-action-controller rails-database-engineering]))
      end
    end
  end

  describe "ChangeVerifierChecksTest" do
    include ChangeVerifierHelpers

    it "documentation only change runs no tools and passes" do
      with_project("README.md" => "1", ".rubocop.yml" => "AllCops: {}\n") do |dir|
        runner = ScriptedRunner.new
        report = verify(dir, files: ["README.md"], runner:, skip: ["runtime_profile"])

        expect(report.dig("overall", "status")).to(eq("pass"))
        expect(runner.calls).to(be_empty)
      end
    end

    it "rubocop runs on changed ruby files only and passes paths after double dash" do
      with_project(".rubocop.yml" => "AllCops: {}\n", "Gemfile" => "",
                   "Gemfile.lock" => "    rubocop (1.0)\n") do |dir|
        runner = ScriptedRunner.new("rubocop" => ScriptedRunner.new.ok('{"files":[],"summary":{"offense_count":0}}'))
        files = ["-rf.rb", "lib/a.rb", "README.md"]
        files.each { |path| write(dir, path) }

        report = verify(dir, files:, runner:, only: ["rubocop"])
        argv = runner.calls.first.fetch(:argv)

        expect(argv.first(3)).to(eq(%w[bundle exec rubocop]))
        expect(argv.last(3)).to(eq(["--", "-rf.rb", "lib/a.rb"]))
        expect(report.dig("checks", "rubocop", "status")).to(eq("pass"))
        expect(report.dig("checks", "rubocop", "summary", "offense_count")).to(eq(0))
      end
    end

    it "rubocop offenses fail the check and are summarised" do
      offenses = { files: [{ path: "lib/a.rb", offenses: [{ cop_name: "Lint/Void", location: { line: 3 } }] }],
                   summary: { offense_count: 1 } }
      with_project(".rubocop.yml" => "AllCops: {}\n", "lib/a.rb" => "1") do |dir|
        runner = ScriptedRunner.new("rubocop" => result(exit_code: 1, stdout: offenses.to_json))

        report = verify(dir, files: ["lib/a.rb"], runner:, only: ["rubocop"])

        expect(report.dig("checks", "rubocop", "status")).to(eq("fail"))
        expect(report.dig("checks", "rubocop", "summary", "offenses"))
          .to(eq(["lib/a.rb:3 Lint/Void"]))
        expect(report.dig("overall", "exit_code")).to(eq(1))
      end
    end

    it "missing tool is skipped and overall is incomplete never pass" do
      with_project(".rubocop.yml" => "AllCops: {}\n", "lib/a.rb" => "1") do |dir|
        lenient = ChangeVerifierHelpers::V.new(root: dir, files: ["lib/a.rb"], only: ["rubocop"],
                                               path_lookup: lambda { |_|
                                                 false
                                               })
        strict = ChangeVerifierHelpers::V.new(root: dir, files: ["lib/a.rb"], only: ["rubocop"],
                                              path_lookup: lambda { |_|
                                                false
                                              },
                                              strict: true)

        report = lenient.call

        expect(report.dig("checks", "rubocop", "status")).to(eq("skipped"))
        expect(report.dig("overall", "status")).to(eq("incomplete"))
        expect(report.dig("overall", "exit_code")).to(eq(0))
        expect(strict.call.dig("overall", "exit_code")).to(eq(3))
      end
    end

    it "bundler missing executable exit 127 is skipped not failed" do
      with_project(".rubocop.yml" => "AllCops: {}\n", "Gemfile" => "",
                   "Gemfile.lock" => "    rubocop (1.0)\n", "lib/a.rb" => "1") do |dir|
        runner = ScriptedRunner.new("rubocop" => result(exit_code: 127,
                                                        stderr: "bundler: command not found: rubocop"))

        report = verify(dir, files: ["lib/a.rb"], runner:, only: ["rubocop"])

        expect(report.dig("checks", "rubocop", "status")).to(eq("skipped"))
      end
    end

    it "test command override is split without a shell" do
      with_project("lib/a.rb" => "1") do |dir|
        runner = ScriptedRunner.new
        verify(dir, files: ["lib/a.rb"], runner:, only: ["tests"],
                    test_command: "echo a; touch pwned")

        expect(runner.calls.first.fetch(:argv)).to(eq(["echo", "a;", "touch", "pwned"]))
      end
    end

    it "rspec is detected from the lockfile and failure fails the check" do
      with_project("spec/a_spec.rb" => "", "Gemfile" => "", "Gemfile.lock" => "    rspec-core (3.13.0)\n",
                   "lib/a.rb" => "1") do |dir|
        runner = ScriptedRunner.new("rspec" => result(exit_code: 1, stdout: "1 failure"))

        report = verify(dir, files: ["lib/a.rb"], runner:, only: ["tests"])

        expect(runner.calls.first.fetch(:argv)).to(eq(%w[bundle exec rspec]))
        expect(report.dig("checks", "tests", "status")).to(eq("fail"))
        expect(report.dig("checks", "tests", "output_tail")).to(include("1 failure"))
      end
    end

    it "no test runner is skipped with an actionable reason" do
      with_project("lib/a.rb" => "1") do |dir|
        report = verify(dir, files: ["lib/a.rb"], only: ["tests"])

        expect(report.dig("checks", "tests", "status")).to(eq("skipped"))
        expect(report.dig("checks", "tests", "reason")).to(include("--test-command"))
      end
    end

    it "no output omits command output tails" do
      with_project("lib/a.rb" => "1") do |dir|
        runner = ScriptedRunner.new("echo" => result(exit_code: 0, stdout: "secret-token"))
        report = verify(dir, files: ["lib/a.rb"], runner:, only: ["tests"], test_command: "echo hi",
                             include_output: false)

        expect(report.dig("checks", "tests").key?("output_tail")).to(be(false))
        expect(JSON.generate(report)).not_to(include("secret-token"))
      end
    end

    it "timeout fails the check" do
      with_project("lib/a.rb" => "1") do |dir|
        runner = ScriptedRunner.new("sleeper" => result(exit_code: 1, timed_out: true))
        report = verify(dir, files: ["lib/a.rb"], runner:, only: ["tests"],
                             test_command: "sleeper", timeout: 7)

        expect(report.dig("checks", "tests", "status")).to(eq("fail"))
        expect(report.dig("checks", "tests", "reason")).to(include("timed out after 7"))
      end
    end

    it "rails checks apply only to rails applications" do
      with_project("lib/a.rb" => "1") do |dir|
        report = verify(dir, files: ["lib/a.rb"], only: %w[brakeman zeitwerk])

        expect(report.dig("checks", "brakeman", "status")).to(eq("not_applicable"))
        expect(report.dig("checks", "zeitwerk", "status")).to(eq("not_applicable"))
      end
    end

    it "rails application runs zeitwerk and brakeman" do
      files = { "config/application.rb" => "", "bin/rails" => "", "app/models/a.rb" => "1",
                "Gemfile" => "", "Gemfile.lock" => "    rails (8.0.0)\n    brakeman (7.0.0)\n" }
      with_project(files) do |dir|
        runner = ScriptedRunner.new("brakeman" => result(exit_code: 0,
                                                         stdout: '{"warnings":[],"errors":[]}'))

        report = verify(dir, files: ["app/models/a.rb"], runner:, only: %w[brakeman zeitwerk])
        commands = runner.calls.map { |call| call.fetch(:argv).join(" ") }

        expect(commands).to(include("bundle exec rails zeitwerk:check"))
        expect(commands.any? { |command| command.start_with?("bundle exec brakeman --no-pager") })
          .to(be(true))
        expect(report.dig("checks", "brakeman", "summary"))
          .to(eq({ "warnings" => 0, "errors" => 0 }))
      end
    end

    it "bundler audit runs only when dependencies changed" do
      with_project("Gemfile" => "", "Gemfile.lock" => "    bundler-audit (0.9.0)\n",
                   "lib/a.rb" => "1") do |dir|
        unchanged = verify(dir, files: ["lib/a.rb"], only: ["bundler_audit"])
        changed = verify(dir, files: ["Gemfile.lock"], only: ["bundler_audit"])

        expect(unchanged.dig("checks", "bundler_audit", "status")).to(eq("not_applicable"))
        expect(changed.dig("checks", "bundler_audit", "status")).to(eq("pass"))
      end
    end

    it "verifier error in one check is reported as fail not raised" do
      with_project("lib/a.rb" => "1") do |dir|
        exploding = Object.new
        def exploding.call(*, **) = raise(StandardError, "boom")

        report = ChangeVerifierHelpers::V.new(root: dir, files: ["lib/a.rb"], only: ["tests"],
                                              test_command: "x", runner: exploding,
                                              path_lookup: ->(_) { true }).call

        expect(report.dig("checks", "tests", "status")).to(eq("fail"))
        expect(report.dig("checks", "tests", "reason")).to(include("boom"))
      end
    end

    it "only and skip select checks and reject unknown ids" do
      with_project("README.md" => "1") do |dir|
        expect(verify(dir, files: ["README.md"], only: ["tests"]).fetch("checks").keys)
          .to(eq(%w[tests]))
        expect(verify(dir, files: ["README.md"], skip: ["tests"]).fetch("checks").keys)
          .not_to(include("tests"))
        expect { ChangeVerifierHelpers::V.new(root: dir, only: ["nope"]) }
          .to(raise_error(ArgumentError))
        expect { ChangeVerifierHelpers::V.new(root: "/nonexistent-#{rand(1_000_000)}") }
          .to(raise_error(ArgumentError))
        expect { ChangeVerifierHelpers::V.new(root: dir, timeout: 0) }
          .to(raise_error(ArgumentError))
      end
    end
  end

  describe "ChangeVerifierStructuralChecksTest" do
    include ChangeVerifierHelpers

    it "gemfile change without lockfile change fails" do
      with_project("Gemfile" => "1", "Gemfile.lock" => "1") do |dir|
        init_repo(dir)
        write(dir, "Gemfile", "2")

        check = verify(dir, only: ["dependency_lock_sync"]).dig("checks", "dependency_lock_sync")

        expect(check.fetch("status")).to(eq("fail"))

        write(dir, "Gemfile.lock", "2")

        expect(verify(dir, only: ["dependency_lock_sync"]).dig("checks", "dependency_lock_sync", "status"))
          .to(eq("pass"))
      end
    end

    it "untracked lockfile makes lock sync not applicable" do
      with_project("Gemfile" => "1") do |dir|
        init_repo(dir)
        write(dir, "Gemfile", "2")

        expect(verify(dir, only: ["dependency_lock_sync"]).dig("checks", "dependency_lock_sync", "status"))
          .to(eq("not_applicable"))
      end
    end

    it "migration without schema dump fails and with it passes" do
      with_project("db/schema.rb" => "1") do |dir|
        init_repo(dir)
        write(dir, "db/migrate/20240101000000_add_x.rb")

        expect(verify(dir, only: ["migration_integrity"]).dig("checks", "migration_integrity", "status"))
          .to(eq("fail"))

        write(dir, "db/schema.rb", "2")

        expect(verify(dir, only: ["migration_integrity"]).dig("checks", "migration_integrity", "status"))
          .to(eq("pass"))
      end
    end

    it "editing a committed migration warns but does not fail overall" do
      with_project("db/schema.rb" => "1", "db/migrate/20240101000000_add_x.rb" => "1") do |dir|
        init_repo(dir)
        write(dir, "db/schema.rb", "2")
        write(dir, "db/migrate/20240101000000_add_x.rb", "2")

        report = verify(dir, only: ["migration_integrity"])

        expect(report.dig("checks", "migration_integrity", "status")).to(eq("warn"))
        expect(report.dig("overall", "status")).to(eq("pass"))
      end
    end

    it "source change without test change warns" do
      with_project("app/models/a.rb" => "1", "spec/models/a_spec.rb" => "1") do |dir|
        warned = verify(dir, files: ["app/models/a.rb"], only: ["test_presence"])
        covered = verify(dir, files: ["app/models/a.rb", "spec/models/a_spec.rb"],
                              only: ["test_presence"])

        expect(warned.dig("checks", "test_presence", "status")).to(eq("warn"))
        expect(covered.dig("checks", "test_presence", "status")).to(eq("pass"))
      end
    end
  end

  describe "ChangeVerifierRunnerTest" do
    # ASCII-only script source that emits the UTF-8 bytes of an em dash. A
    # literal non-ASCII -e script does not parse under a POSIX/US-ASCII locale,
    # which would leave stdout empty and test the locale instead of the runner.
    let(:non_ascii_writer) do
      "STDOUT.write(%q{hello } + [0xE2, 0x80, 0x94].pack(%q{C*}) + %q{ world})"
    end

    it "runner kills a command that exceeds the timeout" do
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      result = RubyAgentSkills::ChangeVerifier::CommandRunner.new
                                                             .call([RbConfig.ruby, "-e",
                                                                    "sleep 30"], chdir: Dir.pwd, timeout: 1)

      expect(result.timed_out).to(be(true))
      expect(Process.clock_gettime(Process::CLOCK_MONOTONIC) - started).to(be < 15)
    end

    it "runner normalizes non ascii command output" do
      result = RubyAgentSkills::ChangeVerifier::CommandRunner.new
                                                             .call([RbConfig.ruby, "-e", non_ascii_writer],
                                                                   chdir: Dir.pwd, timeout: 5)

      expect(result.stdout).to(be_valid_encoding)
      expect(result.stdout).to(eq("hello — world"))
    end

    it "runner reports missing executables without raising" do
      result = RubyAgentSkills::ChangeVerifier::CommandRunner.new.call(
        ["definitely-not-a-real-binary"],
        chdir: Dir.pwd,
        timeout: 5,
      )

      expect(result.status).to(eq(:not_found))
    end

    it "runner does not leak bundler environment into the project" do
      result = RubyAgentSkills::ChangeVerifier::CommandRunner.new.call(
        [RbConfig.ruby, "-e", 'print ENV["BUNDLE_GEMFILE"].inspect'],
        chdir: Dir.pwd,
        timeout: 10,
      )

      expect(result.stdout).to(eq("nil"))
    end
  end

  describe "VerifyChangeCliTest" do
    include ChangeVerifierHelpers

    def cli(dir, *, env: {})
      Open3.capture3(env, RbConfig.ruby, File.join(ROOT_DIR, "bin/verify-change"), dir, *)
    end

    it "json report carries provenance and writes an evidence file" do
      with_project("README.md" => "1") do |dir|
        init_repo(dir)
        write(dir, "README.md", "2")
        out = File.join(dir, "tmp", "evidence.json")

        stdout, stderr, status = cli(dir, "--out", out, "--skip", "runtime_profile")
        report = JSON.parse(stdout)

        expect(status).to(be_success, stderr)
        expect(report.fetch("schema_version")).to(eq(1))
        expect(report.dig("git", "head")).to(eq(git(dir, "rev-parse", "HEAD").strip))
        expect(report.fetch("generated_at")).to(match(/\A\d{4}-\d\d-\d\dT/))
        expect(JSON.parse(File.read(out)).except("generated_at"))
          .to(eq(report.except("generated_at")))
      end
    end

    it "failing change exits one and strict incomplete exits three" do
      with_project("Gemfile" => "1", "Gemfile.lock" => "1", "lib/a.rb" => "1",
                   ".rubocop.yml" => "AllCops: {}\n") do |dir|
        init_repo(dir)
        write(dir, "Gemfile", "2")

        _, _, failing = cli(dir, "--only", "dependency_lock_sync")

        expect(failing.exitstatus).to(eq(1))

        write(dir, "Gemfile.lock", "2")
        write(dir, "lib/a.rb", "2")
        bare_path = File.dirname(Open3.capture2("which", "git").first.strip)
        bin = File.join(dir, "bin-only")
        FileUtils.mkdir_p(bin)
        File.symlink(File.join(bare_path, "git"), File.join(bin, "git"))
        _, _, lenient = cli(dir, "--only", "rubocop", env: { "PATH" => bin })
        _, _, strict = cli(dir, "--only", "rubocop", "--strict", env: { "PATH" => bin })

        expect(lenient.exitstatus).to(eq(0))
        expect(strict.exitstatus).to(eq(3))
      end
    end

    it "usage errors exit two" do
      with_project("README.md" => "1") do |dir|
        expect(cli(dir, "--only", "nope").last.exitstatus).to(eq(2))
        expect(cli(dir, "--format", "xml").last.exitstatus).to(eq(2))
        expect(cli(File.join(dir, "missing")).last.exitstatus).to(eq(2))
      end
    end

    it "markdown format and list checks" do
      with_project("README.md" => "1") do |dir|
        markdown, = cli(dir, "--format", "markdown", "--files", "README.md")
        checks, = cli(dir, "--list-checks")

        expect(markdown).to(include("## Change verification: "))
        expect(markdown).to(include("| rubocop |"))
        expect(checks.split).to(eq(RubyAgentSkills::ChangeVerifier::CHECK_IDS))
      end
    end

    it "verifies this repository layout end to end on a docs only change" do
      stdout, _, status = Open3.capture3(RbConfig.ruby, File.join(ROOT_DIR, "bin/verify-change"), ROOT_DIR,
                                         "--files", "README.md", "--skip", "runtime_profile")

      expect(status).to(be_success)
      expect(JSON.parse(stdout).dig("overall", "status")).to(eq("pass"))
    end

    it "documentation and manifest register the tool" do
      doc = File.read(File.join(ROOT_DIR, "docs/VERIFY_CHANGE.md"), encoding: "UTF-8")
      manifest = YAML.safe_load_file(
        File.join(ROOT_DIR, "skill-manifest.yml"),
        permitted_classes: [],
        aliases: false,
      )

      expect(manifest.dig("installation", "change_verifier")).to(eq("bin/verify-change"))
      RubyAgentSkills::ChangeVerifier::CHECK_IDS.each do |id|
        expect(doc).to(include("`#{id}`"))
      end
    end
  end
end
