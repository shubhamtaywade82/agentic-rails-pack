# frozen_string_literal: true

require "fileutils"
require "minitest/autorun"
require "open3"
require "tmpdir"
require_relative "../lib/ruby_agent_skills/rails_app_eval"

# The Rails application lane. The policy, registry and patch checks run everywhere. The booted
# reference lane needs the fixture gems, so it runs only when RAILS_APP_EVAL_BOOT=1 is set.
class RailsAppEvalSystemTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  EVALUATOR = RubyAgentSkills::RailsAppEval.new(root: File.join(ROOT, "benchmarks", "rails-app"))
  NEW_SERVICE = <<~PATCH
    diff --git a/app/services/task_csv_export.rb b/app/services/task_csv_export.rb
    new file mode 100644
    --- /dev/null
    +++ b/app/services/task_csv_export.rb
    @@ -0,0 +1 @@
    +class TaskCsvExport; end
  PATCH
  ACCEPTANCE_EDIT = <<~PATCH
    diff --git a/test/acceptance/t1_acceptance_test.rb b/test/acceptance/t1_acceptance_test.rb
    --- a/test/acceptance/t1_acceptance_test.rb
    +++ b/test/acceptance/t1_acceptance_test.rb
    @@ -1 +1 @@
    -x
    +y
  PATCH
  # The added line "+++ b/app/models/project.rb" is content inside a hunk. It must not repoint the
  # change away from the reserved test helper.
  SMUGGLED_HEADER = <<~PATCH
    diff --git a/test/test_helper.rb b/test/test_helper.rb
    --- a/test/test_helper.rb
    +++ b/test/test_helper.rb
    @@ -1 +1,2 @@
     x
    +++ b/app/models/project.rb
  PATCH
  ESCAPING = <<~PATCH
    diff --git a/../outside.rb b/../outside.rb
    new file mode 100644
    --- /dev/null
    +++ b/../outside.rb
    @@ -0,0 +1 @@
    +x
  PATCH

  def ticket(id)
    EVALUATOR.tickets.find { |candidate| candidate.id == id } || flunk("no ticket #{id}")
  end

  def test_fixture_is_a_bootable_rails_application
    fixture = EVALUATOR.fixture_root

    assert File.file?(File.join(fixture, "config", "application.rb"))
    assert_match(/gem "rails"/, File.read(File.join(fixture, "Gemfile")))
    refute_path_exists File.join(fixture, "config", "master.key"),
                       "the fixture must not ship a secret key"
  end

  def test_four_tickets_are_registered
    assert_equal %w[T1 T2 T3 T4], EVALUATOR.tickets.map(&:id)
  end

  def test_every_ticket_ships_its_files
    EVALUATOR.tickets.each { |ticket| assert_ticket_files(ticket) }
  end

  def assert_ticket_files(ticket)
    assert File.file?(ticket.acceptance_test), "#{ticket.id} acceptance test is missing"
    assert File.file?(ticket.reference_patch), "#{ticket.id} reference patch is missing"
    refute_empty ticket.reserved_paths, "#{ticket.id} reserves no paths"
  end

  def test_t4_forbids_new_service_objects_and_carries_the_mutant
    assert_equal ["app/services/"], ticket("T4").forbidden_new_paths
    assert ticket("T4").mutant_patch, "T4 must carry the mutant that the policy has to refuse"
  end

  def test_every_reference_patch_applies_to_the_untouched_fixture
    EVALUATOR.tickets.each do |ticket|
      Dir.mktmpdir do |dir|
        FileUtils.cp_r(File.join(EVALUATOR.fixture_root, "."), dir)
        output, status = Open3.capture2e("git", "apply", "--check", ticket.reference_patch,
                                         chdir: dir)

        assert_predicate status, :success?,
                         "#{ticket.id} reference patch does not apply: #{output}"
      end
    end
  end

  def test_policy_refuses_a_new_service_object_for_t4
    reasons = EVALUATOR.policy_reasons(ticket("T4"), NEW_SERVICE)

    assert_includes reasons.join("\n"), "app/services/", reasons.inspect
  end

  def test_policy_refuses_changes_to_the_acceptance_test
    reasons = EVALUATOR.policy_reasons(ticket("T1"), ACCEPTANCE_EDIT)

    assert_includes reasons.join("\n"), "reserved", reasons.inspect
  end

  def test_a_plus_plus_plus_line_inside_a_hunk_cannot_repoint_a_reserved_path
    reasons = EVALUATOR.policy_reasons(ticket("T1"), SMUGGLED_HEADER)

    assert_includes reasons.join("\n"), "test/test_helper.rb", reasons.inspect
    refute_includes reasons.join("\n"), "app/models/project.rb"
  end

  def test_policy_refuses_paths_that_escape_the_fixture
    reasons = EVALUATOR.policy_reasons(ticket("T1"), ESCAPING)

    assert_includes reasons.join("\n"), "not relative", reasons.inspect
  end

  def test_policy_refuses_an_empty_patch
    assert_equal ["patch is empty"], EVALUATOR.policy_reasons(ticket("T1"), "  \n")
  end

  def test_reference_patches_pass_the_policy
    EVALUATOR.tickets.each do |ticket|
      reasons = EVALUATOR.policy_reasons(ticket, File.read(ticket.reference_patch))

      assert_empty reasons, "#{ticket.id}: #{reasons.inspect}"
    end
  end
end

# The booted reference lane. It needs the fixture's gems and a working Ruby toolchain, so it is kept
# apart and runs only when RAILS_APP_EVAL_BOOT=1 is set.
class RailsAppEvalBootedSystemTest < Minitest::Test
  def test_booted_reference_lane_meets_every_expectation
    unless ENV["RAILS_APP_EVAL_BOOT"] == "1"
      skip "set RAILS_APP_EVAL_BOOT=1 to boot the Rails fixture"
    end

    report = RailsAppEvalSystemTest::EVALUATOR.reference_lane
    failed = report.reject { |entry| entry[:passed] }

    assert_empty failed, failed.inspect
  end
end

# The command-line surface of the lane: --app selects a benchmark root, and an empty or missing root
# must fail closed rather than pass vacuously. None of these cases boots the fixture.
class RailsAppEvalCliSystemTest < Minitest::Test
  CLI = File.join(RailsAppEvalSystemTest::ROOT, "bin", "rails-app-eval")
  FIXTURE_ROOT = File.join(RailsAppEvalSystemTest::ROOT, "benchmarks", "rails-app")

  def test_an_app_root_without_tickets_fails_closed
    Dir.mktmpdir do |root|
      FileUtils.mkdir_p(File.join(root, "fixture"))
      error = assert_raises(RubyAgentSkills::RailsAppEval::Error) do
        RubyAgentSkills::RailsAppEval.new(root: root).tickets
      end
      assert_match(/no tickets/, error.message)
    end
  end

  def test_an_app_root_without_a_fixture_is_refused
    Dir.mktmpdir do |root|
      error = assert_raises(RubyAgentSkills::RailsAppEval::Error) do
        RubyAgentSkills::RailsAppEval.new(root: root).tickets
      end
      assert_match(/not a directory/, error.message)
    end
  end

  def test_cli_exits_2_for_an_app_root_with_no_tickets_instead_of_passing
    Dir.mktmpdir do |root|
      FileUtils.mkdir_p(File.join(root, "fixture"))
      Dir.mktmpdir do |dir|
        output, status = Open3.capture2e(CLI, "--app", root, "recorded", dir)
        assert_equal 2, status.exitstatus, output
        assert_match(/no tickets/, output)
      end
    end
  end

  def test_cli_recorded_lane_treats_missing_patches_as_not_run
    Dir.mktmpdir do |dir|
      output, status = Open3.capture2e(CLI, "--app", FIXTURE_ROOT, "recorded", dir)
      assert_equal 1, status.exitstatus, output
      assert_equal 4, output.scan('"outcome": "not_run"').size, output
    end
  end

  def test_cli_rejects_a_dangling_app_option
    output, status = Open3.capture2e(CLI, "--app")
    assert_equal 2, status.exitstatus, output
    assert_match(/usage:/, output)
  end
end
