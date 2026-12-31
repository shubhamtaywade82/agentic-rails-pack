require "rails_helper"

RSpec.describe "The webhooks engine", type: :request do
  let(:body) { { id: "evt_1", type: "refund.succeeded" }.to_json }

  def deliver(body, provider: "payments", signature: sign(body))
    post "/webhooks/#{provider}", params: body,
                                  headers: { "Content-Type" => "application/json", "X-Webhook-Signature" => signature }
  end

  def sign(body) = OpenSSL::HMAC.hexdigest("SHA256", "local-secret", body)

  it "stores a signed event and calls the host's handler once, however often it arrives" do
    allow(PaymentWebhookHandler).to receive(:call)

    perform_enqueued_jobs do
      2.times { deliver(body) }
    end

    expect(response).to have_http_status(:ok)
    expect(Webhooks::Event.count).to eq(1)
    expect(PaymentWebhookHandler).to have_received(:call).once
  end

  it "leaves the event unprocessed when the handler fails" do
    allow(PaymentWebhookHandler).to receive(:call).and_raise("boom")

    deliver(body)

    expect { Webhooks::ProcessEventJob.perform_now(Webhooks::Event.sole.id) }.to raise_error("boom")
    expect(Webhooks::Event.sole.processed_at).to be_nil
  end

  it "rejects a bad signature, an unknown provider and a body that is too large" do
    deliver(body, signature: "0" * 64)
    expect(response).to have_http_status(:unauthorized)

    deliver(body, provider: "other")
    expect(response).to have_http_status(:not_found)

    deliver({ id: "evt_2", padding: "x" * 70_000 }.to_json)
    expect(response).to have_http_status(:content_too_large)

    expect(Webhooks::Event.count).to eq(0)
  end

  it "rejects an event without an id" do
    deliver({ type: "refund.succeeded" }.to_json)

    expect(response).to have_http_status(:bad_request)
  end
end
