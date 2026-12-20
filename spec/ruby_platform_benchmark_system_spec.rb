# frozen_string_literal: true

require "yaml"

RSpec.describe("RubyPlatformBenchmarkSystem") do
  let(:families) do
    {
      "ruby-toolchain" => "ruby-toolchain-contract",
      "ruby-gem-development" => "ruby-gem-development-contract",
    }
  end
  let(:expected_execution) do
    {
      "paired" => true,
      "fresh_workspace_per_run" => true,
      "same_fixture_for_pair" => true,
      "require_same_agent_command_when_using_agent_command" => true,
    }
  end

  def load_yaml(path)
    YAML.safe_load(
      File.read(path, encoding: "UTF-8"),
      permitted_classes: [],
      aliases: false,
    )
  end

  def campaign(family)
    load_yaml(File.join(ROOT_DIR, "benchmarks", family, "campaign.yml"))
  end

  def fixture(family, eval_id)
    load_yaml(File.join(ROOT_DIR, "benchmarks", family, "fixtures.yml"))
      .fetch("fixtures")
      .fetch(eval_id)
  end

  def reference_present?(family, eval_id, fixture_data)
    File.file?(implementation_path(fixture_data)) &&
      reference_files?(family, eval_id)
  end

  def implementation_path(fixture_data)
    File.join(
      ROOT_DIR,
      fixture_data.fetch("root"),
      fixture_data.fetch("implementation_file"),
    )
  end

  def reference_files?(family, eval_id)
    reference_root = File.join(ROOT_DIR, "benchmarks", family, "references", eval_id)

    File.directory?(reference_root) &&
      Dir.glob(File.join(reference_root, "**", "*")).any? { |path| File.file?(path) }
  end

  it "each campaign declares its public evaluation" do
    families.each do |family, eval_id|
      data = campaign(family)

      expect(Array(data.fetch("evaluations"))).to(eq([eval_id]))
      expect(data.dig("execution", "repetitions")).to(eq(3))
      expect(data.dig("controls", "hidden_cases")).to(eq("external-only"))
    end
  end

  it "each campaign uses controlled paired execution" do
    families.each_key do |family|
      execution = campaign(family).fetch("execution")

      expect(execution.slice(*expected_execution.keys)).to(eq(expected_execution))
    end
  end

  it "each fixture registry has pristine reference" do
    all_present = families.all? do |family, eval_id|
      reference_present?(family, eval_id, fixture(family, eval_id))
    end

    expect(all_present).to(be_truthy)
  end

  it "public evaluations are benchmark backed" do
    families.each_key do |family|
      eval_file = File.join(ROOT_DIR, "evals", family, "contract.yml")

      expect(load_yaml(eval_file).fetch("coverage", "benchmark-backed")).not_to(eq("static-only"))
    end
  end

  it "verifiers exist and validate registers this test" do
    validator = File.read(
      File.join(ROOT_DIR, "bin", "validate"),
      encoding: "UTF-8",
    )

    families.each_key do |family|
      verifier = "verify_#{family.tr('-', '_')}_eval.rb"

      expect(File.file?(File.join(ROOT_DIR, "scripts", verifier))).to(be(true))
    end

    expect(validator).to(include("test/ruby_platform_benchmark_system_test.rb"))
  end
end
