# frozen_string_literal: true

require_relative "test_helper"
require_relative "../lib/solution"

class MaintenanceRunnerTest < Minitest::Test
  def setup
    (1..5).each { |id| MaintenanceRecord.create!(id: id, status: "pending") }
    @runner = MaintenanceRunner.new(records: MaintenanceRecord.order(:id))
  end

  def test_rails_application_boots
    assert_predicate Rails.application, :initialized?
    assert_equal 5, MaintenanceRecord.count
  end

  def test_dry_run_does_not_mutate
    before = @runner.dry_run(limit: 2)

    assert_equal [1, 2], before
    assert_equal 5, MaintenanceRecord.where(status: "pending").count
  end

  def test_batching_and_locking_are_bounded
    assert_raises(RuntimeError) { @runner.run(batch_size: 2, lock: true) }
    assert_equal [[1, 2], [3, 4], [5]], @runner.run(batch_size: 2, lock: false)
    assert_equal 5, MaintenanceRecord.where(status: "processed").count
  end

  def test_verification_and_report_are_explicit
    assert @runner.verify(expected_ids: [5, 4, 3, 2, 1])
    assert_equal({ processed: 3, failed: [5] }, @runner.report(processed: 3, failed: [{ id: 5 }]))
  end
end
