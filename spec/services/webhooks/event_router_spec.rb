require "rails_helper"

RSpec.describe Webhooks::EventRouter do
  describe "#call" do
    let!(:charge) { create(:charge, external_id: "ch_789") }

    context "dispute.opened event" do
      let(:webhook_event) do
        create(:webhook_event,
          external_id: "evt_123",
          event_type: "dispute.opened",
          occurred_at: "2026-01-30T12:00:00Z",
          payload: {
            dispute_external_id: "dp_456",
            charge_external_id: "ch_789",
            amount: 5000,
            currency: "usd",
            status: "open"
          })
      end

      it "creates a new dispute" do
        expect {
          described_class.new(webhook_event).call
        }.to change(Dispute, :count).by(1)
      end

      it "creates charge if not found" do
        webhook_event.payload["charge_external_id"] = "ch_new"
        webhook_event.payload["amount"] = 10000

        expect {
          described_class.new(webhook_event).call
        }.to change(Charge, :count).by(1)
      end

      it "creates an audit trail entry" do
        expect {
          described_class.new(webhook_event).call
        }.to change(CaseAction, :count).by(1)
      end

      it "marks webhook_event as processed" do
        described_class.new(webhook_event).call
        expect(webhook_event.reload.status).to eq("processed")
      end
    end

    context "dispute.updated event" do
      let!(:dispute) { create(:dispute, external_id: "dp_456", charge: charge, status: "open") }

      let(:webhook_event) do
        create(:webhook_event,
          external_id: "evt_124",
          event_type: "dispute.updated",
          occurred_at: 1.hour.from_now.iso8601,
          payload: {
            dispute_external_id: "dp_456",
            charge_external_id: "ch_789",
            amount: 5000,
            currency: "usd",
            status: "needs_evidence"
          })
      end

      it "updates dispute status" do
        described_class.new(webhook_event).call
        expect(dispute.reload.status).to eq("needs_evidence")
      end

      it "skips out-of-order events" do
        old_event = create(:webhook_event,
          external_id: "evt_old",
          event_type: "dispute.updated",
          occurred_at: 1.day.ago,
          payload: {
            dispute_external_id: "dp_456",
            charge_external_id: "ch_789",
            amount: 5000,
            currency: "usd",
            status: "needs_evidence"
          })

        dispute.update!(updated_at: Time.current)
        described_class.new(old_event).call
        expect(old_event.reload.status).to eq("skipped")
      end
    end

    context "dispute.closed event" do
      let!(:dispute) { create(:dispute, external_id: "dp_456", charge: charge, status: "awaiting_decision") }

      let(:webhook_event) do
        create(:webhook_event,
          external_id: "evt_125",
          event_type: "dispute.closed",
          occurred_at: 1.hour.from_now.iso8601,
          payload: {
            dispute_external_id: "dp_456",
            charge_external_id: "ch_789",
            amount: 5000,
            currency: "usd",
            status: "won",
            outcome: "won"
          })
      end

      it "closes the dispute with outcome" do
        described_class.new(webhook_event).call
        dispute.reload
        expect(dispute.status).to eq("won")
        expect(dispute.closed_at).not_to be_nil
      end
    end

    context "unknown event type" do
      let(:webhook_event) do
        create(:webhook_event,
          external_id: "evt_unknown",
          event_type: "dispute.something_else",
          occurred_at: Time.current,
          payload: { dispute_external_id: "dp_456" })
      end

      it "marks the event as failed" do
        described_class.new(webhook_event).call
        expect(webhook_event.reload.status).to eq("failed")
        expect(webhook_event.error_message).to include("Unknown event type")
      end
    end
  end
end
