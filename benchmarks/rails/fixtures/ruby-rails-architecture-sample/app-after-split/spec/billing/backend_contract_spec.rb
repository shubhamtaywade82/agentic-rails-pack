require "rails_helper"

# Both sides must pass the same examples before any account is switched over.
RSpec.shared_examples "a refund backend" do
  let(:account) { create_account }

  around { |example| Tenancy.with_account(account.id) { example.run } }

  def request(amount_cents: 500, key: "k1")
    described_class.request_refund(key:, payment_id: "pay_1", amount_cents:)
  end

  it "records a refund that can be read back" do
    request

    expect(described_class.refund_for("k1")).to have_attributes(status: "requested", amount_cents: 500)
  end

  it "records a repeated request once, and enqueues once" do
    expect { 2.times { request } }.to have_enqueued_job.exactly(:once)
  end

  it "rejects a reused key with a different amount" do
    request

    expect { request(amount_cents: 600) }.to raise_error(Billing::KeyReused)
  end

  it "answers nil for an unknown key" do
    expect(described_class.refund_for("nope")).to be_nil
  end

  it "forgets the request when the caller rolls back" do
    Tenancy.transaction do
      request
      raise ActiveRecord::Rollback
    end

    expect(described_class.refund_for("k1")).to be_nil
    expect(enqueued_jobs).to be_empty
  end
end

RSpec.describe Billing::LocalBackend do
  it_behaves_like "a refund backend"
end

RSpec.describe Billing::RemoteBackend do
  it_behaves_like "a refund backend"
end

RSpec.describe Billing, "while accounts move to the service" do
  let(:account) { create_account }

  def request(key)
    Tenancy.with_account(account.id) { Billing.request_refund(key:, payment_id: "pay_1", amount_cents: 500) }
  end

  def counts
    as(account) { [ Billing::Refund.count, Billing::RemoteRefund.count ] }
  end

  it "keeps an old key on the old side, so it cannot be refunded twice" do
    request("old")
    account.update!(billing_service: true)

    request("old")
    request("new")

    expect(counts).to eq([ 1, 1 ])
  end

  it "keeps a remote key on the service after switching back" do
    account.update!(billing_service: true)
    request("k1")
    account.update!(billing_service: false)

    request("k1")

    expect(counts).to eq([ 0, 1 ])
  end
end
