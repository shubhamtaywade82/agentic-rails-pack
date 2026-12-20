# frozen_string_literal: true

require "fileutils"
require "open3"
require "tmpdir"
require "yaml"

module BenchmarkExecutionModelSupport
  FIXTURES_YML = File.join("benchmarks", "rails", "fixtures.yml")
  # A plain_ruby_model fixture, so the negative cases describe a real mismatch.
  # The bootable active-record-contract entry is the one exercised by the
  # support-path cases below.
  PLAIN_FIXTURE = "rails-node-backend-seam"
  PLAIN_GEMFILE = File.join("benchmarks", "rails", "fixtures", PLAIN_FIXTURE, "Gemfile")
  BOOTABLE_SUPPORT = "support_paths: [Gemfile, Gemfile.lock, config, test/test_helper.rb]"

  private

  def audit_copy_with
    Dir.mktmpdir("benchmark-quality") do |dir|
      Dir.children(ROOT_DIR).reject { |name| name == ".git" }.each do |name|
        FileUtils.cp_r(File.join(ROOT_DIR, name), dir)
      end
      yield(dir)
      Open3.capture3(RbConfig.ruby, File.join(dir, "scripts", "audit_benchmark_quality.rb"),
                     chdir: dir)
    end
  end
end

RSpec.describe("BenchmarkQuality") do
  describe "BenchmarkQualitySystemTest" do
    it "benchmark quality audit passes" do
      stdout, stderr, status = Open3.capture3(
        RbConfig.ruby,
        File.join(ROOT_DIR, "scripts", "audit_benchmark_quality.rb"),
        chdir: ROOT_DIR,
      )

      expect(status).to(be_success, "#{stdout}\n#{stderr}")
      expect(stdout).to(include("Benchmark quality audit passed."))
    end

    it "public campaigns use controlled paired execution" do
      Dir[File.join(ROOT_DIR, "benchmarks", "*", "campaign.yml")].each do |path|
        text = File.read(path, encoding: "UTF-8")

        required_contracts = %w[
          paired: true
          fresh_workspace_per_run: true
          same_fixture_for_pair: true
          require_same_agent_command_when_using_agent_command: true
        ]

        required_contracts.each do |contract|
          expect(text).to(include(contract), "#{path} missing #{contract}")
        end
        expect(text).to(match(/repetitions:\s+3/), "#{path} must default to three repetitions")
        expect(text).to(include("hidden_cases: external-only"),
                        "#{path} must disclose public/hidden benchmark boundary")
      end
    end

    it "rails campaign covers every public rails evaluation" do
      public_ids = Dir[File.join(ROOT_DIR, "evals", "rails", "*.yml")].map { |path|
        YAML.safe_load(File.read(path, encoding: "UTF-8")).fetch("id")
      }.sort
      campaign = YAML.safe_load(File.read(File.join(ROOT_DIR, "benchmarks", "rails", "campaign.yml"),
                                          encoding: "UTF-8"))

      expect(Array(campaign.fetch("evaluations")).sort).to(eq(public_ids))
      expect(campaign.fetch("controls").fetch("require_all_public_evaluations")).to(be_truthy)
    end

    it "design pattern campaign covers every public design pattern evaluation" do
      public_ids = Dir[File.join(ROOT_DIR, "evals", "design-patterns", "*.yml")].map { |path|
        YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [],
                                                           aliases: false).fetch("id")
      }.sort
      campaign = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "benchmarks", "design-patterns", "campaign.yml"),
                  encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      )

      expect(Array(campaign.fetch("evaluations")).sort).to(eq(public_ids))
    end

    it "design pattern campaign uses current corpus revision" do
      campaign = YAML.safe_load(
        File.read(File.join(ROOT_DIR, "benchmarks", "design-patterns", "campaign.yml"),
                  encoding: "UTF-8"),
        permitted_classes: [],
        aliases: false,
      )

      expect(campaign.fetch("version")).to(eq(3))
      expect(campaign.fetch("source")).to(eq("design-pattern-system-v2"))
      expect(campaign.fetch("id")).to(eq("design-patterns-public-v2"))
    end

    it "unbenchmarked public evaluations are explicitly classified" do
      static_only = Dir[
        File.join(ROOT_DIR, "evals", "agent-workflow", "*.yml"),
        File.join(ROOT_DIR, "evals", "data-modeling", "*.yml"),
        File.join(ROOT_DIR, "evals", "rails-react-integration", "*.yml"),
        File.join(ROOT_DIR, "evals", "stack-minimality", "*.yml"),
      ].flatten.sort

      static_only.each do |path|
        data = YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)

        expect(data.fetch("coverage")).to(eq("static-only"), path)
      end

      expect(static_only.length).to(eq(33))
    end

    it "benchmark campaign result schema keeps provenance" do
      schema = File.read(File.join(ROOT_DIR, "docs", "BENCHMARK_CAMPAIGN_RESULT_SCHEMA.md"),
                         encoding: "UTF-8")

      %w[campaign_version evaluation_set source fixture_root verifier execution
         controls].each do |field|
        expect(schema).to(include(field))
      end
    end
  end

  # Execution-model declarations in benchmarks/rails/fixtures.yml must match the
  # fixtures on disk. Each negative case runs against a full copy of the
  # repository with one edit, because the audit resolves fixtures relative to its
  # own script location.
  describe "BenchmarkExecutionModelTest" do
    include BenchmarkExecutionModelSupport

    let(:fixtures_yml) { BenchmarkExecutionModelSupport::FIXTURES_YML }
    let(:plain_fixture) { BenchmarkExecutionModelSupport::PLAIN_FIXTURE }
    let(:plain_gemfile) { BenchmarkExecutionModelSupport::PLAIN_GEMFILE }
    let(:bootable_support) { BenchmarkExecutionModelSupport::BOOTABLE_SUPPORT }

    it "plain ruby fixture that boots rails is rejected" do
      _stdout, stderr, status = audit_copy_with do |dir|
        File.write(File.join(dir, plain_gemfile), %(source "https://rubygems.org"\ngem "rails"\n))
      end

      expect(status).not_to(be_success)
      expect(stderr).to(include(
                          "fixture #{plain_fixture} declares plain_ruby_model but is a Rails application",
                        ))
    end

    it "rails application declaration without a rails app is rejected" do
      _stdout, stderr, status = audit_copy_with do |dir|
        path = File.join(dir, fixtures_yml)
        declaration = "  #{plain_fixture}:\n    execution_model: rails_application\n"
        File.write(path, File.read(path).sub("  #{plain_fixture}:\n", declaration))
      end

      expect(status).not_to(be_success)
      expect(stderr).to(include(
                          "fixture #{plain_fixture} declares rails_application but has no Rails application",
                        ))
    end

    # The grader restores these support paths from the pristine fixture, so the
    # audit must require the application's Gemfile, lockfile and config to be listed.
    it "rails application must restore its lockfile and config" do
      _stdout, stderr, status = audit_copy_with do |dir|
        path = File.join(dir, fixtures_yml)
        File.write(path,
                   File.read(path).sub(bootable_support,
                                       "support_paths: [Gemfile, config, test/test_helper.rb]"))
      end

      expect(status).not_to(be_success)
      expect(stderr).to(include("rails_application must list Gemfile.lock in support_paths"))
    end

    it "rails application support paths must exist" do
      _stdout, stderr, status = audit_copy_with do |dir|
        path = File.join(dir, fixtures_yml)
        File.write(path,
                   File.read(path).sub(bootable_support,
                                       bootable_support.sub("test_helper.rb", "missing_helper.rb")))
      end

      expect(status).not_to(be_success)
      expect(stderr).to(include("support path test/missing_helper.rb does not exist"))
    end

    it "unknown execution model is rejected" do
      _stdout, stderr, status = audit_copy_with do |dir|
        path = File.join(dir, fixtures_yml)
        File.write(path,
                   File.read(path).sub("execution_model: plain_ruby_model", "execution_model: bogus"))
      end

      expect(status).not_to(be_success)
      expect(stderr).to(include(
                          "execution_model \"bogus\" must be one of plain_ruby_model, rails_application",
                        ))
    end

    it "plain ruby fixture without justification is rejected" do
      _stdout, stderr, status = audit_copy_with do |dir|
        path = File.join(dir, fixtures_yml)
        File.write(path, File.read(path).sub(/^\s*execution_model_justification:.*\n/, ""))
      end

      expect(status).not_to(be_success)
      expect(stderr).to(include("plain_ruby_model must declare non-empty execution_model_justification"))
    end
  end
end
