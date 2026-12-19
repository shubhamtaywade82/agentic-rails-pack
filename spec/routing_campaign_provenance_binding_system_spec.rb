# frozen_string_literal: true

require "digest"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe "RoutingCampaignProvenanceBindingSystem" do
  let(:runner) { File.join(ROOT_DIR, "bin", "routing-campaign-provenance-verify") }

  it "source requires preflight" do
    Dir.mktmpdir("routing-provenance") do |dir|
      _out, err, status = Open3.capture3(RbConfig.ruby, runner, dir, chdir: ROOT_DIR)

      expect(status).not_to be_success
      expect(err).to include("preflight.json not found")
    end
  end

  it "accepts current repository identity from preflight" do
    Dir.mktmpdir("routing-provenance") do |dir|
      sha = Open3.capture2("git", "-C", ROOT_DIR, "rev-parse", "HEAD").first.strip
      files = {
        "manifest_sha256" => "skill-manifest.yml",
        "campaign_manifest_sha256" => "router/ROUTING_CAMPAIGN.yml",
        "routing_cases_sha256" => "router/ROUTING_CASES.yml",
        "routing_contract_sha256" => "router/ROUTING.md"
      }
      repository = { "git_sha" => sha }
      files.each { |key, path| repository[key] = Digest::SHA256.file(File.join(ROOT_DIR, path)).hexdigest }
      preflight = { "repository" => repository }
      File.write(File.join(dir, "preflight.json"), JSON.pretty_generate(preflight))
      out, err, status = Open3.capture3(RbConfig.ruby, runner, dir, chdir: ROOT_DIR)

      expect(status).to be_success, "#{out}\n#{err}"
      expect(out).to include("repository hashes: matched")
    end
  end

  it "rejects content drift even when git sha is allowed" do
    Dir.mktmpdir("routing-provenance") do |dir|
      sha = Open3.capture2("git", "-C", ROOT_DIR, "rev-parse", "HEAD").first.strip
      repository = {
        "git_sha" => sha,
        "manifest_sha256" => "0" * 64,
        "campaign_manifest_sha256" => Digest::SHA256.file(File.join(ROOT_DIR,
                                                                    "router/ROUTING_CAMPAIGN.yml")).hexdigest,
        "routing_cases_sha256" => Digest::SHA256.file(File.join(ROOT_DIR,
                                                                "router/ROUTING_CASES.yml")).hexdigest,
        "routing_contract_sha256" => Digest::SHA256.file(File.join(ROOT_DIR,
                                                                   "router/ROUTING.md")).hexdigest
      }
      File.write(File.join(dir, "preflight.json"),
                 JSON.pretty_generate({ "repository" => repository }))
      _out, err, status = Open3.capture3(RbConfig.ruby, runner, dir, "--allow-repository-drift",
                                         chdir: ROOT_DIR)

      expect(status).not_to be_success
      expect(err).to include("manifest_sha256 mismatch")
    end
  end

  it "validator executes this system test" do
    validator = File.read(File.join(ROOT_DIR, "bin", "validate"), encoding: "UTF-8")

    expect(validator).to include("test/routing_campaign_provenance_binding_system_test.rb")
  end
end
