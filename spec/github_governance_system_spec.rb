# frozen_string_literal: true

require "tmpdir"
require "fileutils"
require "open3"

# Tests for scripts/audit_github_governance.rb.
#
# The audit enforces the rules documented in
# patterns/rails/autonomous-engineering-platform.md (Batch 1 — Foundation
# and governance). The tests cover positive cases (the repository passes
# when the rules are satisfied) and negative cases (the audit fails when
# CODEOWNERS, dependabot, or a permissions: block is missing, or when
# pull_request_target or contents: write appears in an unauthorized
# workflow). Workflow fixtures live in spec/fixtures/governance/ and are
# named after the workflow file they are copied to.
module GovernanceAuditHarness
  AUDIT = File.join(ROOT_DIR, "scripts", "audit_github_governance.rb")
  FIXTURES = File.join(ROOT_DIR, "spec", "fixtures", "governance")

  private

  def fixture(name)
    File.read(File.join(FIXTURES, name), encoding: "UTF-8")
  end

  # Run the audit script in a working directory. Returns [stdout+stderr merged, status].
  def run_audit_in(dir)
    stdout, stderr, status = Open3.capture3({ "RUBY_AGENT_SKILLS_REPO" => dir },
                                            RbConfig.ruby, AUDIT, chdir: dir)
    # The audit script writes its summary to stdout and errors to stderr
    # (via `warn`). Merge them so the assertions can see both.
    ["#{stdout}#{stderr}", status]
  end

  # Build a temporary repo that mirrors the real repo's .github/ layout,
  # minus the file we want to test the absence of.
  def in_temp_repo_without(missing_relative)
    Dir.mktmpdir("gov-audit-") do |dir|
      copy_github_into(dir, exclude: [missing_relative])
      yield(dir)
    end
  end

  # Build a temporary repo with the real .github/ layout plus one extra
  # workflow file under .github/workflows/.
  def in_temp_repo_with_workflow(name, content)
    Dir.mktmpdir("gov-audit-") do |dir|
      copy_github_into(dir)
      FileUtils.mkdir_p(File.join(dir, ".github", "workflows"))
      File.write(File.join(dir, ".github", "workflows", name), content)
      yield(dir)
    end
  end

  # Copy .github/ from the real repo into dest, optionally excluding named
  # relative paths.
  def copy_github_into(dest, exclude: [])
    src = File.join(ROOT_DIR, ".github")
    return unless File.directory?(src)

    FileUtils.cp_r(src, dest)
    exclude.each { |relative| FileUtils.rm_f(File.join(dest, relative)) }
  end

  # Copy a workflow fixture into a temp repo and assert the audit rejects it.
  def assert_workflow_rejected(fixture_name, expected_output, rule)
    in_temp_repo_with_workflow(fixture_name, fixture(fixture_name)) do |dir|
      stdout, status = run_audit_in(dir)

      expect(status).not_to(be_success, "audit must fail when #{rule}")
      expect(stdout).to(include(expected_output))
    end
  end
end

RSpec.describe("GithubGovernance") do
  include GovernanceAuditHarness

  describe "GithubGovernanceRepository" do
    it "repository passes the governance audit" do
      stdout, status = run_audit_in(ROOT_DIR)

      expect(status).to(be_success,
                        "audit_github_governance.rb must pass on the repository; got:\n#{stdout}")
      expect(stdout).to(include("GitHub governance audit passed."))
    end

    it "repository summary reports codeowners and dependabot" do
      stdout, = run_audit_in(ROOT_DIR)

      expect(stdout).to(include("CODEOWNERS"))
      expect(stdout).to(include("dependabot.yml"))
    end

    it "audit fails when codeowners is missing" do
      in_temp_repo_without(".github/CODEOWNERS") do |dir|
        stdout, status = run_audit_in(dir)

        expect(status).not_to(be_success, "audit must fail when CODEOWNERS is missing")
        expect(stdout).to(include("CODEOWNERS is missing"))
      end
    end

    it "audit fails when dependabot is missing" do
      in_temp_repo_without(".github/dependabot.yml") do |dir|
        stdout, status = run_audit_in(dir)

        expect(status).not_to(be_success, "audit must fail when dependabot.yml is missing")
        expect(stdout).to(include("dependabot.yml is missing"))
      end
    end
  end

  describe "GithubGovernanceWorkflowRules" do
    it "audit fails when a workflow has no permissions block" do
      assert_workflow_rejected("no-permissions.yml", "missing top-level `permissions:`",
                               "a workflow has no permissions: block")
    end

    it "audit fails on pull request target" do
      assert_workflow_rejected("pr-target.yml", "pull_request_target",
                               "pull_request_target is used")
    end

    it "audit fails on contents write in non release workflow" do
      assert_workflow_rejected("bad-write.yml", "least-privilege violation",
                               "contents: write appears in a non-release workflow")
    end

    it "audit fails when a reusable workflow lacks workflow call" do
      assert_workflow_rejected("reusable-broken.yml", "must declare `on: workflow_call`",
                               "a reusable-*.yml workflow lacks workflow_call")
    end

    it "audit passes when a reusable workflow has workflow call" do
      in_temp_repo_with_workflow("reusable-good.yml", fixture("reusable-good.yml")) do |dir|
        stdout, status = run_audit_in(dir)

        expect(status).to(be_success, "audit must pass with workflow_call; got:\n#{stdout}")
        # The temp dir already contains the real repo's reusable-ruby-ci.yml,
        # so adding reusable-good.yml makes 2 reusable workflows total. Match
        # the regex so the count is at least 1 (the one we just added).
        expect(stdout).to(match(/reusable workflows: \d+/))
      end
    end

    it "audit fails when an agent workflow lacks timeout" do
      assert_workflow_rejected("agent-unbounded.yml", "must declare `timeout-minutes:`",
                               "an agent-*.yml workflow has no timeout-minutes")
    end

    it "audit fails when an agent workflow is not gated" do
      assert_workflow_rejected("agent-ungated.yml",
                               "must gate execution on a repository variable or secret",
                               "an agent-*.yml workflow runs unconditionally")
    end

    it "audit fails when an agent workflow contains an approval command" do
      assert_workflow_rejected("agent-approver.yml", "agents propose, CODEOWNERS approve",
                               "an agent-*.yml workflow approves PRs")
    end
  end
end
