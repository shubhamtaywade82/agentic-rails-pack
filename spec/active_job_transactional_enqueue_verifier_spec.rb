# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"

RSpec.describe "ActiveJobTransactionalEnqueueVerifier" do
  ROOT_e71963 = File.expand_path("..", __dir__)
  VERIFIER = File.join(ROOT_e71963, "scripts", "verify_active_job_eval.rb")
  REMOVED_CONFIG = "Rails.application.config.active_job.enqueue_after_transaction_commit = true"

  def run_functional(source)
    Dir.mktmpdir do |workspace|
      FileUtils.mkdir_p(File.join(workspace, "app", "jobs"))
      File.write(File.join(workspace, "app", "jobs", "publish_account_job.rb"), source)
      eval_file = File.join(workspace, "evaluation.yml")
      File.write(eval_file, YAML.dump("id" => "transactional-enqueue", "checks" => ["functional"]))
      result_file = File.join(workspace, "result.json")

      Open3.capture3(
        {
          "RUBY_AGENT_EVAL_ROOT" => ROOT_e71963,
          "RUBY_AGENT_EVAL_FILE" => eval_file,
          "RUBY_AGENT_EVAL_RESULT_FILE" => result_file
        },
        RbConfig.ruby, VERIFIER,
        chdir: workspace
      )
      JSON.parse(File.read(result_file, encoding: "UTF-8")).dig("checks", "functional")
    end
  end

  it "per job setting passes the functional check" do
    functional = run_functional(<<~RUBY)
      class PublishAccountJob < ApplicationJob
        self.enqueue_after_transaction_commit = true
      end
    RUBY

    expect(functional.fetch("status")).to eq("pass")
  end

  it "removed config key fails even though its name matches" do
    functional = run_functional("#{REMOVED_CONFIG}\n" \
                                "class PublishAccountJob < ApplicationJob\nend\n")

    expect(functional.fetch("status")).to eq("fail")
    expect(functional.fetch("evidence")).to include("removed in Rails 8.1")
  end

  it "removed config key still fails when a per job setting is present" do
    functional = run_functional(<<~RUBY)
      #{REMOVED_CONFIG}
      class PublishAccountJob < ApplicationJob
        self.enqueue_after_transaction_commit = true
      end
    RUBY

    expect(functional.fetch("status")).to eq("fail")
  end

  it "missing setting fails the functional check" do
    functional = run_functional("class PublishAccountJob < ApplicationJob\nend\n")

    expect(functional.fetch("status")).to eq("fail")
    expect(functional.fetch("evidence")).to include("configuration missing")
  end
end
