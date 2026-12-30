require "rails_helper"

RSpec.describe ProcessOrderJob, type: :job do
  it "enqueues the job" do
    expect {
      ProcessOrderJob.perform_later(1)
    }.to have_enqueued_job(ProcessOrderJob).with(1)
  end
end
