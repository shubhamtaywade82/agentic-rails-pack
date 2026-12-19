# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"

RSpec.describe("ActiveJobTransactionalEnqueueVerifier") do
  let(:verifier) { File.join(ROOT_DIR, "scripts", "verify_active_job_eval.rb") }
  let(:removed_config) do
    "Rails.application.config.active_job.enqueue_after_transaction_commit = true"
  end

  def write_functional_fixture(workspace, source)
    FileUtils.mkdir_p(File.join(workspace, "app", "jobs"))
    File.write(File.join(workspace, "app", "jobs", "publish_account_job.rb"), source)
    eval_file = File.join(workspace, "evaluation.yml")
    File.write(eval_file, YAML.dump("id" => "transactional-enqueue", "checks" => ["functional"]))
    [eval_file, File.join(workspace, "result.json")]
  end

  def run_functional(source)
    Dir.mktmpdir do |workspace|
      eval_file, result_file = write_functional_fixture(workspace, source)
      env = { "RUBY_AGENT_EVAL_ROOT" => ROOT_DIR, "RUBY_AGENT_EVAL_FILE" => eval_file,
              "RUBY_AGENT_EVAL_RESULT_FILE" => result_file }

      Open3.capture3(env, RbConfig.ruby, verifier, chdir: workspace)
      JSON.parse(File.read(result_file, encoding: "UTF-8")).dig("checks", "functional")
    end
  end

  it "per job setting passes the functional check" do
    functional = run_functional(<<~RUBY)
      class PublishAccountJob < ApplicationJob
        self.enqueue_after_transaction_commit = true
      end
    RUBY

    expect(functional.fetch("status")).to(eq("pass"))
  end

  it "removed config key fails even though its name matches" do
    functional = run_functional("#{removed_config}\n" \
                                "class PublishAccountJob < ApplicationJob\nend\n")

    expect(functional.fetch("status")).to(eq("fail"))
    expect(functional.fetch("evidence")).to(include("removed in Rails 8.1"))
  end

  it "removed config key still fails when a per job setting is present" do
    functional = run_functional(<<~RUBY)
      #{removed_config}
      class PublishAccountJob < ApplicationJob
        self.enqueue_after_transaction_commit = true
      end
    RUBY

    expect(functional.fetch("status")).to(eq("fail"))
  end

  it "missing setting fails the functional check" do
    functional = run_functional("class PublishAccountJob < ApplicationJob\nend\n")

    expect(functional.fetch("status")).to(eq("fail"))
    expect(functional.fetch("evidence")).to(include("configuration missing"))
  end
end
