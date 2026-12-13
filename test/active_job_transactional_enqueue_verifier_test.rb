# frozen_string_literal: true

require "minitest/autorun"
require "fileutils"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"

# Drives scripts/verify_active_job_eval.rb for the transactional-enqueue evaluation in
# temporary workspaces. The application-wide config key was removed in Rails 8.1 and is
# ignored there, so the verifier must not accept it, even though its name matches.
class ActiveJobTransactionalEnqueueVerifierTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  VERIFIER = File.join(ROOT, "scripts", "verify_active_job_eval.rb")
  REMOVED_CONFIG = "Rails.application.config.active_job.enqueue_after_transaction_commit = true"

  def test_per_job_setting_passes_the_functional_check
    functional = run_functional(<<~RUBY)
      class PublishAccountJob < ApplicationJob
        self.enqueue_after_transaction_commit = true
      end
    RUBY

    assert_equal "pass", functional.fetch("status")
  end

  def test_removed_config_key_fails_even_though_its_name_matches
    functional = run_functional("#{REMOVED_CONFIG}\n" \
                                "class PublishAccountJob < ApplicationJob\nend\n")

    assert_equal "fail", functional.fetch("status")
    assert_includes functional.fetch("evidence"), "removed in Rails 8.1"
  end

  def test_removed_config_key_still_fails_when_a_per_job_setting_is_present
    functional = run_functional(<<~RUBY)
      #{REMOVED_CONFIG}
      class PublishAccountJob < ApplicationJob
        self.enqueue_after_transaction_commit = true
      end
    RUBY

    assert_equal "fail", functional.fetch("status")
  end

  def test_missing_setting_fails_the_functional_check
    functional = run_functional("class PublishAccountJob < ApplicationJob\nend\n")

    assert_equal "fail", functional.fetch("status")
    assert_includes functional.fetch("evidence"), "configuration missing"
  end

  private

  def run_functional(source) # rubocop:disable Metrics/MethodLength
    Dir.mktmpdir do |workspace|
      FileUtils.mkdir_p(File.join(workspace, "app", "jobs"))
      File.write(File.join(workspace, "app", "jobs", "publish_account_job.rb"), source)
      eval_file = File.join(workspace, "evaluation.yml")
      File.write(eval_file, YAML.dump("id" => "transactional-enqueue", "checks" => ["functional"]))
      result_file = File.join(workspace, "result.json")

      Open3.capture3(
        {
          "RUBY_AGENT_EVAL_ROOT" => ROOT,
          "RUBY_AGENT_EVAL_FILE" => eval_file,
          "RUBY_AGENT_EVAL_RESULT_FILE" => result_file
        },
        RbConfig.ruby, VERIFIER,
        chdir: workspace
      )
      JSON.parse(File.read(result_file, encoding: "UTF-8")).dig("checks", "functional")
    end
  end
end
