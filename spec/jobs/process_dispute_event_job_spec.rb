require "rails_helper"

RSpec.describe ProcessDisputeEventJob, type: :job do
  let!(:charge) { create(:charge, external_id: "ch_789") }
  let(:webhook_event) do
    create(:webhook_event,
      external_id: "evt_123",
      event_type: "dispute.opened",
      occurred_at: Time.current,
      payload: {
        dispute_external_id: "dp_456",
        charge_external_id: "ch_789",
        amount: 5000,
        currency: "usd",
        status: "open"
      })
  end

  it "processes the webhook event" do
    expect {
      described_class.perform_now(webhook_event.id)
    }.to change(Dispute, :count).by(1)

    expect(webhook_event.reload.status).to eq("processed")
  end

  it "skips already processed events" do
    webhook_event.mark_processed!

    expect {
      described_class.perform_now(webhook_event.id)
    }.not_to change(Dispute, :count)
  end

  it "marks event as failed on error and re-raises" do
    allow(Webhooks::EventRouter).to receive(:new).and_raise(StandardError, "boom")

    expect {
      described_class.perform_now(webhook_event.id)
    }.to raise_error(StandardError, "boom")

    expect(webhook_event.reload.status).to eq("failed")
  end
end
