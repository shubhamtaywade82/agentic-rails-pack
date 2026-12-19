# frozen_string_literal: true

require "json"
require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe "RubyPlatformCampaignRunnerSystem" do
  ROOT_b9ca07 = File.expand_path("..", __dir__)
  FAMILIES = %w[ruby-toolchain ruby-gem-development].freeze

  def campaign_command(family, output)
    [
      RbConfig.ruby, File.join(ROOT_b9ca07, "bin", "benchmark"), "campaign",
      "--manifest", File.join(ROOT_b9ca07, "benchmarks", family, "campaign.yml"),
      "--agent-command", "true", "--runs", "3", "--continue-on-failure",
      "--output", output
    ]
  end

  def campaign_result(family, output)
    path = File.join(output, "campaign.json")
    result = JSON.parse(File.read(path, encoding: "UTF-8"))
    result.dig("evaluations", "#{family}-contract")
  end

  def run_campaign(family)
    Dir.mktmpdir("ruby-platform-campaign") do |output|
      _, _, status = Open3.capture3(*campaign_command(family, output), chdir: ROOT_b9ca07)
      [status.success?, campaign_result(family, output)]
    end
  rescue StandardError
    [false, nil]
  end

  def complete_campaign?(family)
    success, evaluation = run_campaign(family)
    success &&
      evaluation &&
      evaluation["complete"] == true &&
      evaluation["baseline_completed_repetitions"] == 3 &&
      evaluation["skills_completed_repetitions"] == 3
  end

  it "foundation campaigns complete three paired repetitions" do
    failures = FAMILIES.reject { |family| complete_campaign?(family) }

    expect(failures).to be_empty, "foundation benchmark campaign smoke run did not complete"
  end
end
