require "rails_helper"

RSpec.describe Billing::DeliverRefundJob do
  let(:account) { create_account(billing_service: true, automatic_refunds: true) }
  let(:service) { StubService.new(**reply) }
  let(:reply) { {} }
  let(:request) { as(account) { Billing::RemoteRefund.create!(account_id: account.id, key: "k1", payment_id: "pay_1", amount_cents: 500) } }

  before { allow(Rails.configuration.x).to receive(:billing_service_url).and_return(service.url) }
  after { service.stop }

  def deliver
    Tenancy.with_account(account.id) { described_class.perform_now(request.id) }
  end

  def stored
    as(account) { request.reload }
  end

  it "sends the request with an idempotency key and records the answer" do
    deliver

    sent = service.requests.sole
    expect(sent[:head]).to match(/^Idempotency-Key: #{account.id}:k1\r$/i)
    expect(JSON.parse(sent[:body])).to eq("payment_id" => "pay_1", "amount_cents" => 500)
    expect(stored.delivered_at).to be_present
  end

  it "does not send again once delivered" do
    deliver
    deliver

    expect(service.requests.size).to eq(1)
  end

  context "when the service answers 503" do
    let(:reply) { { status: 503 } }

    it "stays undelivered and tries again later" do
      expect { deliver }.to have_enqueued_job(described_class)
      expect(stored.delivered_at).to be_nil
    end
  end

  context "when the service refuses" do
    let(:reply) { { status: 422 } }

    it "marks the refund failed and does not retry" do
      expect { deliver }.not_to have_enqueued_job
      expect(stored.status).to eq("failed")
    end
  end

  context "when the service is silent" do
    let(:reply) { { delay: 1 } }

    it "gives up after the read timeout, having sent once" do
      client = Billing::ServiceClient.new(read_timeout: 0.2)

      expect { client.request_refund(idempotency_key: "1:k1", payment_id: "pay_1", amount_cents: 500) }
        .to raise_error(Billing::ServiceClient::Unavailable, "Net::ReadTimeout")
      expect(service.requests.size).to eq(1)
    end
  end
end

RSpec.describe Billing, "results from the billing service", type: :request do
  let(:account) { create_account(billing_service: true, automatic_refunds: true) }
  let!(:request_row) do
    as(account) do
      Billing::RemoteRefund.create!(account_id: account.id, key: "k1", payment_id: "pay_1",
                                    amount_cents: 500, updated_at: 1.hour.ago)
    end
  end

  def report(status, id:)
    body = { id:, reference: "#{account.id}:k1", status: }.to_json
    signature = OpenSSL::HMAC.hexdigest("SHA256", "local-secret", body)

    perform_enqueued_jobs do
      post "/webhooks/billing", params: body, headers: { "Content-Type" => "application/json",
                                                         "X-Webhook-Signature" => signature }
    end
  end

  def status = as(account) { request_row.reload.status }

  it "records the first final result and ignores a later one" do
    report "succeeded", id: "evt_1"
    report "failed", id: "evt_2"

    expect(status).to eq("succeeded")
  end

  it "keeps a final result that arrives before the answer to the request" do
    client = instance_double(Billing::ServiceClient)
    allow(Billing::ServiceClient).to receive(:new).and_return(client)
    allow(client).to receive(:request_refund) do
      report "succeeded", id: "evt_1"
      "requested"
    end

    Tenancy.with_account(account.id) { Billing::DeliverRefundJob.perform_now(request_row.id) }

    expect(status).to eq("succeeded")
  end

  it "has the sweeper send a request whose job was lost" do
    expect { Billing::SweepRefundsJob.perform_now }.to have_enqueued_job(Billing::DeliverRefundJob).with(request_row.id)
  end

  it "keeps the kill switch: nothing is delivered while automatic refunds are off" do
    account.update!(automatic_refunds: false)

    expect { Billing::SweepRefundsJob.perform_now }.not_to have_enqueued_job
    Tenancy.with_account(account.id) { Billing::DeliverRefundJob.perform_now(request_row.id) }
    expect(as(account) { request_row.reload.delivered_at }).to be_nil
  end
end
