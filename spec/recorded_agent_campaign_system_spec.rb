# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"

# The recorded model campaign replays real model recordings through the
# ordinary campaign runner and grades them with the real verifiers. This
# test pins the properties that make the evidence trustworthy: the
# recording set is registered and structurally sound, the replay
# completes paired runs through the actual runner machinery in more than
# one campaign family, the result files carry the recorded agent
# metadata plus the workspace patch evidence, and the replay adapter
# refuses a workspace that does not match the recorded fixture manifest.
RSpec.describe("RecordedAgentCampaignSystem") do
  around do |example|
    if defined?(Bundler)
      Bundler.with_unbundled_env { example.run }
    else
      example.run
    end
  end

  let(:set_id) { "recorded-model-campaign-v1" }
  let(:set_dir) { File.join(ROOT_DIR, "agent-recordings", set_id) }
  let(:entries) do
    YAML.safe_load_file(File.join(set_dir, "recording-set.yml")).fetch("recordings")
  end

  it "recording set registration matches its recordings" do
    registered = entries.map { |entry| entry.fetch("evaluation") }

    expect(Dir.children(set_dir).grep_v(/\.yml\z/).sort).to(eq(registered.uniq.sort))
    expect(registered.tally.select { |_evaluation, count| count > 1 }).to(be_empty)
    expect(entries.reject { |entry| File.file?(File.join(ROOT_DIR, entry.fetch("manifest"))) }).to(be_empty)
  end

  it "every recording is structurally sound" do
    entries.each do |entry|
      evaluation = entry.fetch("evaluation")

      expect(recording_errors(File.join(set_dir, evaluation), evaluation)).to(be_empty)
    end
  end

  it "every recording passes its verifier dimensions" do
    Dir.mktmpdir("recorded-campaign") do |output|
      expect(run_set(output)).to(be_success)

      entries.each do |entry|
        evaluation = entry.fetch("evaluation")
        dimensions = campaign_result(output, evaluation).fetch("dimensions")

        expect(dimension_tallies_pass(dimensions)).to(be_truthy, "#{evaluation} dimensions all pass")
      end
    end
  end

  it "toolchain recording completes a paired run" do
    Dir.mktmpdir("recorded-campaign") do |output|
      expect(run_set(output, "ruby-toolchain-contract")).to(be_success)
      expect(campaign_result(output, "ruby-toolchain-contract").fetch("complete")).to(be_truthy)
    end
  end

  it "database recording completes a paired run" do
    Dir.mktmpdir("recorded-campaign") do |output|
      expect(run_set(output, "transaction-lock")).to(be_success)
      expect(campaign_result(output, "transaction-lock").fetch("complete")).to(be_truthy)
    end
  end

  it "gem recording writes solution and extended tests" do
    Dir.mktmpdir("recorded-campaign") do |output|
      expect(run_set(output, "ruby-gem-development-contract")).to(be_success)
      baseline, = pair_results(output, "ruby-gem-development-contract")
      written = baseline.dig("agent", "metadata", "recorded_agent", "files_written")

      expect(written).to(include("test/test_solution.rb"))
      expect(written).to(include("lib/solution.rb"))
    end
  end

  it "result files carry agent evidence and patch" do
    Dir.mktmpdir("recorded-campaign") do |output|
      run_set(output, "ruby-toolchain-contract")
      baseline, skills = pair_results(output, "ruby-toolchain-contract")

      expect(baseline.dig("agent", "metadata", "provider")).to(eq("z.ai"))
      integrity = skills.dig("agent", "metadata", "recorded_agent", "integrity")

      expect(integrity.fetch("skill_selection_verified")).to(be_truthy)
      expect(baseline.dig("patch", "diff")).not_to(be_empty)
    end
  end

  it "replay adapter refuses a tampered workspace" do
    Dir.mktmpdir("recorded-adapter") do |sandbox|
      workspace = tampered_workspace(sandbox)
      _out, err, status = replay(sandbox, workspace)

      expect(status).not_to(be_success)
      expect(err).to(include("workspace does not match"))
    end
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to(include("test/recorded_agent_campaign_system_test.rb"))
  end

  def run_set(output, evaluation = nil)
    command = [RbConfig.ruby, File.join(ROOT_DIR, "bin", "recorded-agent-benchmark"),
               "--recordings", set_id, "--runs", "1", "--output", output]
    command += ["--evaluation", evaluation] unless evaluation.nil?
    _out, _err, status = Open3.capture3(*command, chdir: ROOT_DIR)

    status
  end

  def campaign_result(output, evaluation)
    path = File.join(output, evaluation, "campaign.json")
    JSON.parse(File.read(path, encoding: "UTF-8")).fetch("evaluations").fetch(evaluation)
  end

  def pair_results(output, evaluation)
    result = campaign_result(output, evaluation)
    baseline = JSON.parse(File.read(result.fetch("baseline_results").first, encoding: "UTF-8"))
    skills = JSON.parse(File.read(result.fetch("skills_results").first, encoding: "UTF-8"))
    [baseline, skills]
  end

  def recording_errors(recording_dir, evaluation)
    %w[baseline skills].flat_map do |config|
      configuration_errors(recording_dir, evaluation, config)
    end
  end

  def configuration_errors(recording_dir, evaluation, configuration)
    path = File.join(recording_dir, configuration, "recording.json")
    return ["missing recording: #{path}"] unless File.file?(path)

    recording = JSON.parse(File.read(path, encoding: "UTF-8"))
    recording_file_errors(recording, evaluation, configuration)
  end

  def recording_file_errors(recording, evaluation, configuration)
    errors = recording_identity_errors(recording, evaluation, configuration)
    errors.concat(file_errors(recording["files"]))
    errors.concat(fingerprint_errors(recording["context_fingerprint"]))
    errors
  end

  def recording_identity_errors(recording, evaluation, configuration)
    errors = []
    errors << "evaluation mismatch" unless recording["evaluation"] == evaluation
    errors << "configuration mismatch" unless recording["configuration"] == configuration
    errors << "schema version" unless recording["recording_schema_version"] == 1
    errors
  end

  def file_errors(files)
    errors = []
    errors << "no recorded files" unless files.is_a?(Hash) && !files.empty?
    errors.concat(path_errors((files || {}).keys))
    errors
  end

  def dimension_tallies_pass(dimensions)
    dimensions.values.all? do |counts|
      counts.values.all?({ "pass" => 1 })
    end
  end

  def path_errors(paths)
    paths.select { |relative| relative.start_with?("/") || relative.split("/").include?("..") }
         .map { |relative| "unsafe recorded path: #{relative}" }
  end

  def fingerprint_errors(fingerprint)
    workspace = fingerprint.is_a?(Hash) ? fingerprint.fetch("workspace", {}) : {}
    prompt_digest = fingerprint.is_a?(Hash) ? fingerprint["prompt_sha256"] : nil
    digests = [prompt_digest] + workspace.values
    digests.compact.reject { |digest| digest.to_s.match?(/\A[0-9a-f]{64}\z/) }
           .map { |digest| "malformed digest: #{digest}" }
  end

  def tampered_workspace(sandbox)
    fixture = File.join(ROOT_DIR, "benchmarks", "ruby-toolchain", "fixtures", "ruby-toolchain-contract")
    workspace = File.join(sandbox, "workspace")
    FileUtils.cp_r(fixture, workspace)
    solution = File.join(workspace, "lib", "solution.rb")
    File.write(solution, "class Tampered; end\n", encoding: "UTF-8")
    workspace
  end

  def replay(sandbox, workspace)
    evaluation = YAML.safe_load_file(File.join(ROOT_DIR, "evals", "ruby-toolchain", "contract.yml"))
    prompt_path = File.join(sandbox, "prompt.md")
    File.write(prompt_path, evaluation.fetch("prompt"), encoding: "UTF-8")
    write_baseline_manifest(sandbox)

    Open3.capture3(adapter_env(sandbox, workspace, prompt_path), RbConfig.ruby,
                   File.join(ROOT_DIR, "adapters", "recorded_agent.rb"), set_id)
  end

  def write_baseline_manifest(sandbox)
    manifest = File.join(sandbox, "manifest.json")
    payload = "#{JSON.pretty_generate('skills' => [], 'patterns' => [])}\n"
    File.write(manifest, payload, encoding: "UTF-8")
  end

  def adapter_env(sandbox, workspace, prompt_path)
    {
      "RUBY_AGENT_EVAL_ID" => "ruby-toolchain-contract",
      "RUBY_AGENT_WORKSPACE" => workspace,
      "RUBY_AGENT_EVAL_PROMPT" => prompt_path,
      "RUBY_AGENT_SKILL_MANIFEST" => File.join(sandbox, "manifest.json"),
      "RUBY_AGENT_SKILLS_ENABLED" => "false",
      "RUBY_AGENT_METADATA_FILE" => File.join(sandbox, "metadata.json"),
    }
  end
end
