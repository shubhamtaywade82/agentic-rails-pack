# frozen_string_literal: true

require "fileutils"
require "minitest/autorun"
require "open3"
require "tmpdir"
require "yaml"

class BenchmarkQualitySystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  def test_benchmark_quality_audit_passes
    stdout, stderr, status = Open3.capture3(
      RbConfig.ruby,
      File.join(ROOT, "scripts", "audit_benchmark_quality.rb"),
      chdir: ROOT
    )

    assert status.success?, "#{stdout}\n#{stderr}"
    assert_includes stdout, "Benchmark quality audit passed."
  end

  def test_public_campaigns_use_controlled_paired_execution
    Dir[File.join(ROOT, "benchmarks", "*", "campaign.yml")].each do |path|
      text = File.read(path, encoding: "UTF-8")

      %w[
        paired: true
        fresh_workspace_per_run: true
        same_fixture_for_pair: true
        require_same_agent_command_when_using_agent_command: true
      ].each { |contract| assert_includes text, contract, "#{path} missing #{contract}" }
      assert_match(/repetitions:\s+3/, text, "#{path} must default to three repetitions")
      assert_includes text, "hidden_cases: external-only", "#{path} must disclose public/hidden benchmark boundary"
    end
  end

  def test_rails_campaign_covers_every_public_rails_evaluation
    public_ids = Dir[File.join(ROOT, "evals", "rails", "*.yml")].map do |path|
      YAML.safe_load(File.read(path, encoding: "UTF-8")).fetch("id")
    end.sort
    campaign = YAML.safe_load(File.read(File.join(ROOT, "benchmarks", "rails", "campaign.yml"), encoding: "UTF-8"))

    assert_equal public_ids, Array(campaign.fetch("evaluations")).sort
    assert_equal true, campaign.fetch("controls").fetch("require_all_public_evaluations")
  end

  def test_design_pattern_campaign_covers_every_public_design_pattern_evaluation
    public_ids = Dir[File.join(ROOT, "evals", "design-patterns", "*.yml")].map do |path|
      YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false).fetch("id")
    end.sort
    campaign = YAML.safe_load(
      File.read(File.join(ROOT, "benchmarks", "design-patterns", "campaign.yml"), encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false
    )

    assert_equal public_ids, Array(campaign.fetch("evaluations")).sort
  end

  def test_design_pattern_campaign_uses_current_corpus_revision
    campaign = YAML.safe_load(
      File.read(File.join(ROOT, "benchmarks", "design-patterns", "campaign.yml"), encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false
    )

    assert_equal 3, campaign.fetch("version")
    assert_equal "design-pattern-system-v2", campaign.fetch("source")
    assert_equal "design-patterns-public-v2", campaign.fetch("id")
  end

  def test_unbenchmarked_public_evaluations_are_explicitly_classified
    static_only = Dir[
      File.join(ROOT, "evals", "agent-workflow", "*.yml"),
      File.join(ROOT, "evals", "data-modeling", "*.yml"),
      File.join(ROOT, "evals", "rails-react-integration", "*.yml"),
      File.join(ROOT, "evals", "react-typescript", "*.yml"),
      File.join(ROOT, "evals", "stack-minimality", "*.yml")
    ].flatten.sort

    static_only.each do |path|
      data = YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [], aliases: false)

      assert_equal "static-only", data.fetch("coverage"), path
    end

    assert_equal 34, static_only.length
  end

  def test_benchmark_campaign_result_schema_keeps_provenance
    schema = File.read(File.join(ROOT, "docs", "BENCHMARK_CAMPAIGN_RESULT_SCHEMA.md"), encoding: "UTF-8")

    %w[campaign_version evaluation_set source fixture_root verifier execution controls].each do |field|
      assert_includes schema, field
    end
  end
end

# Execution-model declarations in benchmarks/rails/fixtures.yml must match the
# fixtures on disk. Each negative case runs against a full copy of the
# repository with one edit, because the audit resolves fixtures relative to its
# own script location.
class BenchmarkExecutionModelTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  FIXTURES_YML = File.join("benchmarks", "rails", "fixtures.yml")
  CONTRACT_GEMFILE = File.join("benchmarks", "rails", "fixtures", "active-record-contract", "Gemfile")

  def audit_copy_with
    Dir.mktmpdir("benchmark-quality") do |dir|
      Dir.children(ROOT).reject { |name| name == ".git" }.each do |name|
        FileUtils.cp_r(File.join(ROOT, name), dir)
      end
      yield dir
      Open3.capture3(RbConfig.ruby, File.join(dir, "scripts", "audit_benchmark_quality.rb"), chdir: dir)
    end
  end

  def test_plain_ruby_fixture_that_boots_rails_is_rejected
    _stdout, stderr, status = audit_copy_with do |dir|
      File.write(File.join(dir, CONTRACT_GEMFILE), %(source "https://rubygems.org"\ngem "rails"\n))
    end

    refute_predicate status, :success?
    assert_includes stderr, "fixture active-record-contract declares plain_ruby_model but is a Rails application"
  end

  def test_rails_application_declaration_without_a_rails_app_is_rejected
    _stdout, stderr, status = audit_copy_with do |dir|
      path = File.join(dir, FIXTURES_YML)
      declaration = "  active-record-contract:\n    execution_model: rails_application\n"
      File.write(path, File.read(path).sub("  active-record-contract:\n", declaration))
    end

    refute_predicate status, :success?
    assert_includes stderr, "fixture active-record-contract declares rails_application but has no Rails application"
  end

  def test_unknown_execution_model_is_rejected
    _stdout, stderr, status = audit_copy_with do |dir|
      path = File.join(dir, FIXTURES_YML)
      File.write(path, File.read(path).sub("execution_model: plain_ruby_model", "execution_model: bogus"))
    end

    refute_predicate status, :success?
    assert_includes stderr, "execution_model \"bogus\" must be one of plain_ruby_model, rails_application"
  end
end
