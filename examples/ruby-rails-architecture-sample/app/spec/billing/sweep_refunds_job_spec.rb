require "rails_helper"

RSpec.describe Billing::SweepRefundsJob do
  let(:account) { create_account(automatic_refunds: true) }

  it "sends stale refunds again, each for its own account" do
    other = create_account(automatic_refunds: true)
    mine = create_refund(account, updated_at: 1.hour.ago)
    theirs = create_refund(other, status: "sending", updated_at: 1.hour.ago)

    described_class.perform_now

    sent = enqueued_jobs.map { |job| [ job["account_id"], job["arguments"].sole ] }
    expect(sent).to contain_exactly([ account.id, mine.id ], [ other.id, theirs.id ])
  end

  it "leaves fresh and finished refunds alone" do
    create_refund(account)
    create_refund(account, status: "failed", updated_at: 1.hour.ago)

    expect { described_class.perform_now }.not_to have_enqueued_job
  end

  it "leaves accounts with automatic refunds off alone" do
    create_refund(create_account, updated_at: 1.hour.ago)

    expect { described_class.perform_now }.not_to have_enqueued_job
  end
end
