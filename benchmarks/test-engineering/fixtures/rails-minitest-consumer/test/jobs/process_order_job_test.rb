require "test_helper"

class ProcessOrderJobTest < ActiveJob::TestCase
  test "enqueues job" do
    assert_enqueued_with(job: ProcessOrderJob) do
      ProcessOrderJob.perform_later(1)
    end
  end
end
