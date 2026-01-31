require "rails_helper"

RSpec.describe WebhookEvent, type: :model do
  describe "validations" do
    subject { build(:webhook_event) }

    it { should validate_presence_of(:external_id) }
    it { should validate_presence_of(:event_type) }
    it { should validate_uniqueness_of(:external_id).scoped_to(:event_type) }
  end

  describe "states" do
    it "starts as pending" do
      event = build(:webhook_event)
      expect(event.status).to eq("pending")
    end
  end

  describe "#mark_processed!" do
    it "updates status and processed_at" do
      event = create(:webhook_event)
      event.mark_processed!
      expect(event.status).to eq("processed")
      expect(event.processed_at).not_to be_nil
    end
  end

  describe "#mark_failed!" do
    it "updates status and error_message" do
      event = create(:webhook_event)
      event.mark_failed!("Something went wrong")
      expect(event.status).to eq("failed")
      expect(event.error_message).to eq("Something went wrong")
    end
  end
end
