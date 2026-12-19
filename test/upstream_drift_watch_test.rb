# frozen_string_literal: true

require "json"
require "minitest/autorun"
require "yaml"
require_relative "../lib/ruby_agent_skills/upstream_drift_watch"

class UpstreamDriftWatchTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  def watch(ruby_items, rails_items)
    RubyAgentSkills::UpstreamDriftWatch.new(
      registry_path: File.join(ROOT, "framework-drift.yml"),
      ruby_json: ruby_items.to_json,
      rails_json: rails_items.to_json,
    ).call
  end

  def test_covered_upstream_releases_report_no_lag_without_mutating_files
    result = watch([{ "tag_name" => "v4.0.6", "prerelease" => false }],
                   [{ "number" => "8.1.4.1", "prerelease" => false }])

    refute(result.fetch("lagging"))
    assert_empty(result.fetch("missing_ruby_series"))
    assert_empty(result.fetch("missing_rails_series"))
  end

  def test_uncovered_minor_releases_report_lag_and_ignore_prereleases
    ruby_items = [{ "tag_name" => "v4.1.0-preview1", "prerelease" => true },
                  { "tag_name" => "v4.1.0", "prerelease" => false }]
    result = watch(ruby_items, [{ "number" => "8.2.0", "prerelease" => false }])

    assert(result.fetch("lagging"))
    assert_equal(["4.1"], result.fetch("missing_ruby_series"))
    assert_equal(["8.2"], result.fetch("missing_rails_series"))
  end

  def test_scheduled_workflow_is_sha_pinned_and_read_only
    workflow = File.read(
      File.join(ROOT, ".github", "workflows", "framework-drift-watch.yml"),
      encoding: "UTF-8",
    )

    tokens = %w[schedule: check_upstream_framework_drift.rb steps.watch.outputs.lagging]

    assert(tokens.all? { |token| workflow.include?(token) })
    assert_match(%r{actions/checkout@[0-9a-f]{40}}, workflow)
  end
end
