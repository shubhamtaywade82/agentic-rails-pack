require "rails_helper"

RSpec.describe Billing::RefundProcessing do
  let(:account) { create_account(automatic_refunds: true) }
  let(:refund) { create_refund(account) }
  let(:gateway) { instance_double(Billing::Gateway) }
  let(:receipt) { Billing::Gateway::Receipt.new(refund_id: "re_1") }

  def process
    Tenancy.with_account(account.id) { described_class.new(refund.id, gateway:).call }
  end

  def status
    as(account) { refund.reload.status }
  end

  it "sends the refund with a reference that is unique across accounts" do
    allow(gateway).to receive(:refund).and_return(receipt)

    process

    expect(gateway).to have_received(:refund)
      .with(reference: "#{account.id}:#{refund.key}", payment_id: "pay_1", amount_cents: 500)
    expect(status).to eq("succeeded")
  end

  it "has no transaction of its own open while it calls the provider" do
    outside = ApplicationRecord.lease_connection.open_transactions
    during = nil
    allow(gateway).to receive(:refund) do
      during = ApplicationRecord.lease_connection.open_transactions
      receipt
    end

    process

    expect(during).to eq(outside)
  end

  it "asks the provider after a timeout, and never sends twice" do
    allow(gateway).to receive(:refund).and_raise(Billing::Gateway::Unavailable)
    allow(gateway).to receive(:lookup).and_return(receipt)

    expect { process }.to raise_error(Billing::Gateway::Unavailable)
    expect(status).to eq("sending")

    process

    expect(gateway).to have_received(:refund).once
    expect(status).to eq("succeeded")
  end

  it "stays undecided while the provider has no record" do
    stuck = create_refund(account, status: "sending")
    allow(gateway).to receive(:lookup).and_return(nil)

    expect { Tenancy.with_account(account.id) { described_class.new(stuck.id, gateway:).call } }
      .to raise_error(Billing::RefundProcessing::Unconfirmed)
    expect(as(account) { stuck.reload.status }).to eq("sending")
  end

  it "marks a refused refund as failed" do
    allow(gateway).to receive(:refund).and_raise(Billing::Gateway::Declined)

    process

    expect(status).to eq("failed")
  end

  it "does nothing for a finished refund" do
    allow(gateway).to receive(:refund).and_return(receipt)
    process
    process

    expect(gateway).to have_received(:refund).once
  end

  it "waits while automatic refunds are off" do
    account.update!(automatic_refunds: false)

    process # the double would raise on any call

    expect(status).to eq("requested")
  end

  it "announces the result once" do
    allow(gateway).to receive(:refund).and_return(receipt)
    events = []
    subscriber = ->(event) { events << event.payload }

    ActiveSupport::Notifications.subscribed(subscriber, "refund_finished.billing") do
      process
      process
    end

    expect(events).to eq([ { account_id: account.id, key: refund.key, status: "succeeded" } ])
  end

  it "never sends a refund that was paid by hand" do
    Tenancy.with_account(account.id) { 2.times { Billing.mark_paid_by_hand(refund.key) } }

    process # the double would raise on any call

    expect(status).to eq("paid_by_hand")
  end

  it "will not close a refund the provider already made" do
    done = create_refund(account, status: "succeeded", provider_refund_id: "re_9")

    expect { Tenancy.with_account(account.id) { Billing.mark_paid_by_hand(done.key) } }
      .to raise_error(Billing::Refund::InvalidTransition)
  end

  it "rejects a move the state machine does not allow" do
    as(account) do
      expect { refund.transition_to!("succeeded") }.to raise_error(Billing::Refund::InvalidTransition)
    end
  end
end
