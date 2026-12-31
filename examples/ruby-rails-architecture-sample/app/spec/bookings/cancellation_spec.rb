require "rails_helper"

RSpec.describe Bookings, ".cancel" do
  let(:account) { create_account }

  def cancel(booking, **options)
    Tenancy.with_account(account.id) { described_class.cancel(booking.id, **options) }
  end

  def reload(booking)
    as(account) { booking.reload }
  end

  def refunds
    as(account) { Billing::Refund.all.to_a }
  end

  it "cancels the booking and records one refund" do
    booking = create_booking(account)

    summary = cancel(booking)

    expect(summary.status).to eq("cancelled")
    expect(summary.refund).to have_attributes(status: "requested", amount_cents: 5_000)
    expect(refunds.size).to eq(1)
  end

  it "changes nothing the second time, and sends no second job" do
    booking = create_booking(account)
    first = cancel(booking)

    expect { expect(cancel(booking)).to eq(first) }.not_to have_enqueued_job
    expect(refunds.size).to eq(1)
  end

  it "records no refund when the policy gives nothing back" do
    booking = create_booking(account, starts_at: 1.hour.from_now)

    expect(cancel(booking).refund).to be_nil
    expect(refunds).to be_empty
  end

  it "refuses once the booking has started" do
    booking = create_booking(account, starts_at: 1.minute.ago)

    expect { cancel(booking) }.to raise_error(Bookings::TooLate)
    expect(reload(booking)).to be_confirmed
  end

  it "cannot see another account's booking" do
    other = create_booking(create_account)

    expect { cancel(other) }.to raise_error(Bookings::NotFound)
  end

  it "keeps the booking when the refund cannot be recorded" do
    booking = create_booking(account)
    allow(Billing).to receive(:request_refund).and_raise(ActiveRecord::StatementInvalid, "boom")

    expect { cancel(booking) }.to raise_error(ActiveRecord::StatementInvalid)
    expect(reload(booking)).to be_confirmed
  end

  it "sends the job only when the outermost transaction commits" do
    booking = create_booking(account)

    expect do
      Tenancy.with_account(account.id) do
        Tenancy.transaction do
          described_class.cancel(booking.id)
          raise ActiveRecord::Rollback
        end
      end
    end.not_to have_enqueued_job

    expect(reload(booking)).to be_confirmed
    expect(refunds).to be_empty
  end

  it "sends the job with the account on it" do
    booking = create_booking(account)

    cancel(booking)

    expect(enqueued_jobs.sole).to include("account_id" => account.id)
  end

  it "rejects a key that already names a different refund" do
    Tenancy.with_account(account.id) do
      Billing.request_refund(key: "k1", payment_id: "pay_1", amount_cents: 100)

      expect { Billing.request_refund(key: "k1", payment_id: "pay_1", amount_cents: 200) }
        .to raise_error(Billing::KeyReused)
    end
  end
end
