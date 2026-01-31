require "rails_helper"

RSpec.describe "Webhooks::Disputes", type: :request do
  let(:valid_payload) do
    {
      event_id: "evt_123",
      event_type: "dispute.opened",
      dispute_external_id: "dp_456",
      charge_external_id: "ch_789",
      amount: 5000,
      currency: "usd",
      status: "open",
      occurred_at: "2026-01-30T12:00:00Z"
    }
  end

  describe "POST /webhooks/disputes" do
    it "returns 200 and enqueues a job" do
      expect {
        post "/webhooks/disputes", params: valid_payload, as: :json
      }.to have_enqueued_job(ProcessDisputeEventJob)

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["status"]).to eq("accepted")
    end

    it "returns 422 for missing required fields" do
      post "/webhooks/disputes", params: { event_type: "dispute.opened" }, as: :json
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "creates a webhook_event record" do
      expect {
        post "/webhooks/disputes", params: valid_payload, as: :json
      }.to change(WebhookEvent, :count).by(1)
    end

    it "returns 200 for duplicate events (idempotent)" do
      post "/webhooks/disputes", params: valid_payload, as: :json
      expect(response).to have_http_status(:ok)

      post "/webhooks/disputes", params: valid_payload, as: :json
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["status"]).to eq("duplicate")
    end
  end
end
