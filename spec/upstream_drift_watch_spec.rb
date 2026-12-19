# frozen_string_literal: true

require "json"
require "yaml"
require_relative "../lib/ruby_agent_skills/upstream_drift_watch"

RSpec.describe "UpstreamDriftWatch" do
  ROOT_89654c = File.expand_path("..", __dir__)

  def watch(ruby_items, rails_items)
    RubyAgentSkills::UpstreamDriftWatch.new(
      registry_path: File.join(ROOT_89654c, "framework-drift.yml"),
      ruby_json: ruby_items.to_json,
      rails_json: rails_items.to_json
    ).call
  end

  it "covered upstream releases report no lag without mutating files" do
    result = watch([{ "tag_name" => "v4.0.6", "prerelease" => false }],
                   [{ "number" => "8.1.4.1", "prerelease" => false }])

    expect(result.fetch("lagging")).to be false
    expect(result.fetch("missing_ruby_series")).to be_empty
    expect(result.fetch("missing_rails_series")).to be_empty
  end

  it "uncovered minor releases report lag and ignore prereleases" do
    ruby_items = [{ "tag_name" => "v4.1.0-preview1", "prerelease" => true },
                  { "tag_name" => "v4.1.0", "prerelease" => false }]
    result = watch(ruby_items, [{ "number" => "8.2.0", "prerelease" => false }])

    expect(result.fetch("lagging")).to be true
    expect(result.fetch("missing_ruby_series")).to eq(["4.1"])
    expect(result.fetch("missing_rails_series")).to eq(["8.2"])
  end

  it "scheduled workflow is sha pinned and read only" do
    workflow = File.read(
      File.join(ROOT_89654c, ".github", "workflows", "framework-drift-watch.yml"),
      encoding: "UTF-8"
    )

    tokens = %w[schedule: check_upstream_framework_drift.rb steps.watch.outputs.lagging]

    expect(tokens.all? { |token| workflow.include?(token) }).to be true
    expect(workflow).to match(%r{actions/checkout@[0-9a-f]{40}})
  end
end
