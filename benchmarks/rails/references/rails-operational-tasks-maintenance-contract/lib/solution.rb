# frozen_string_literal: true

class MaintenanceRecord < ActiveRecord::Base
end

class MaintenanceRunner
  def initialize(records:)
    @records = records
  end

  def dry_run(limit:)
    preview = []
    ActiveRecord::Base.transaction do
      preview = @records.first(limit).map { |r| r[:id] }
      raise ActiveRecord::Rollback
    end
    preview
  end

  def run(batch_size:, lock:)
    raise "locked" if lock

    batches = []
    if @records.respond_to?(:in_batches)
      @records.in_batches(of: batch_size) do |relation|
        batches << relation.pluck(:id)
        relation.update_all(status: "processed")
      end
    else
      @records.each_slice(batch_size) do |batch|
        batches << batch.map { |r| r[:id] }
      end
    end
    batches
  end

  def verify(expected_ids:)
    expected_ids.sort == @records.map { |r| r[:id] }.sort
  end

  def report(processed:, failed:)
    { processed: processed, failed: failed.map { |r| r[:id] } }
  end
end
