# frozen_string_literal: true

require "fileutils"
require "open3"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/rails_app_eval"

# The Rails application lane. The policy, registry and patch checks run everywhere. The booted
# reference lane needs the fixture gems, so it runs only when RAILS_APP_EVAL_BOOT=1 is set.
RSpec.describe("RailsAppEvalSystem") do
  let(:evaluator) do
    RubyAgentSkills::RailsAppEval.new(root: File.join(ROOT_DIR, "benchmarks", "rails-app"))
  end
  let(:new_service) do
    <<~PATCH
      diff --git a/app/services/task_csv_export.rb b/app/services/task_csv_export.rb
      new file mode 100644
      --- /dev/null
      +++ b/app/services/task_csv_export.rb
      @@ -0,0 +1 @@
      +class TaskCsvExport; end
    PATCH
  end
  let(:acceptance_edit) do
    <<~PATCH
      diff --git a/test/acceptance/t1_acceptance_test.rb b/test/acceptance/t1_acceptance_test.rb
      --- a/test/acceptance/t1_acceptance_test.rb
      +++ b/test/acceptance/t1_acceptance_test.rb
      @@ -1 +1 @@
      -x
      +y
    PATCH
  end
  # The added line "+++ b/app/models/project.rb" is content inside a hunk. It must not repoint the
  # change away from the reserved test helper.
  let(:smuggled_header) do
    <<~PATCH
      diff --git a/test/test_helper.rb b/test/test_helper.rb
      --- a/test/test_helper.rb
      +++ b/test/test_helper.rb
      @@ -1 +1,2 @@
       x
      +++ b/app/models/project.rb
    PATCH
  end
  let(:escaping) do
    <<~PATCH
      diff --git a/../outside.rb b/../outside.rb
      new file mode 100644
      --- /dev/null
      +++ b/../outside.rb
      @@ -0,0 +1 @@
      +x
    PATCH
  end

  def ticket(id)
    evaluator.tickets.find { |candidate| candidate.id == id } || raise(ArgumentError, "no ticket #{id}")
  end

  describe "RailsAppEvalSystemTest" do
    it "fixture is a bootable rails application" do
      fixture = evaluator.fixture_root

      expect(File.file?(File.join(fixture, "config", "application.rb"))).to(be(true))
      expect(File.read(File.join(fixture, "Gemfile"))).to(include("gem \"rails\""))
      expect(File.exist?(File.join(fixture, "config", "master.key"))).to(
        be(false),
        "the fixture must not ship a secret key",
      )
    end

    it "four tickets are registered" do
      expect(evaluator.tickets.map(&:id)).to(eq(%w[T1 T2 T3 T4]))
    end

    it "every ticket ships its files" do
      evaluator.tickets.each { |ticket| assert_ticket_files(ticket) }
    end

    def assert_ticket_files(ticket)
      expect(File.file?(ticket.acceptance_test)).to(
        be(true),
        "#{ticket.id} acceptance test is missing",
      )
      expect(File.file?(ticket.reference_patch)).to(
        be(true),
        "#{ticket.id} reference patch is missing",
      )
      expect(ticket.reserved_paths).not_to(be_empty, "#{ticket.id} reserves no paths")
    end

    it "t4 forbids new service objects and carries the mutant" do
      expect(ticket("T4").forbidden_new_paths).to(eq(["app/services/"]))
      expect(ticket("T4").mutant_patch).to(
        be_truthy,
        "T4 must carry the mutant that the policy has to refuse",
      )
    end

    it "every reference patch applies to the untouched fixture" do
      evaluator.tickets.each do |ticket|
        Dir.mktmpdir do |dir|
          FileUtils.cp_r(File.join(evaluator.fixture_root, "."), dir)
          output, status = Open3.capture2e("git", "apply", "--check", ticket.reference_patch,
                                           chdir: dir)

          expect(status).to(be_success,
                            "#{ticket.id} reference patch does not apply: #{output}")
        end
      end
    end

    it "policy refuses a new service object for t4" do
      reasons = evaluator.policy_reasons(ticket("T4"), new_service)

      expect(reasons.join("\n")).to(include("app/services/"), reasons.inspect)
    end

    it "policy refuses changes to the acceptance test" do
      reasons = evaluator.policy_reasons(ticket("T1"), acceptance_edit)

      expect(reasons.join("\n")).to(include("reserved"), reasons.inspect)
    end

    it "a plus plus plus line inside a hunk cannot repoint a reserved path" do
      reasons = evaluator.policy_reasons(ticket("T1"), smuggled_header)

      expect(reasons.join("\n")).to(include("test/test_helper.rb"), reasons.inspect)
      expect(reasons.join("\n")).not_to(include("app/models/project.rb"))
    end

    it "policy refuses paths that escape the fixture" do
      reasons = evaluator.policy_reasons(ticket("T1"), escaping)

      expect(reasons.join("\n")).to(include("not relative"), reasons.inspect)
    end

    it "policy refuses an empty patch" do
      expect(evaluator.policy_reasons(ticket("T1"), "  \n")).to(eq(["patch is empty"]))
    end

    it "reference patches pass the policy" do
      evaluator.tickets.each do |ticket|
        reasons = evaluator.policy_reasons(ticket, File.read(ticket.reference_patch))

        expect(reasons).to(be_empty, "#{ticket.id}: #{reasons.inspect}")
      end
    end
  end

  # The booted reference lane. It needs the fixture's gems and a working Ruby toolchain, so it is kept
  # apart and runs only when RAILS_APP_EVAL_BOOT=1 is set.
  describe "RailsAppEvalBootedSystemTest" do
    it "booted reference lane meets every expectation" do
      skip("set RAILS_APP_EVAL_BOOT=1 to boot the Rails fixture") unless ENV["RAILS_APP_EVAL_BOOT"] == "1"

      report = evaluator.reference_lane
      failed = report.reject { |entry| entry[:passed] }

      expect(failed).to(be_empty, failed.inspect)
    end
  end
end
