require "rails_helper"

RSpec.describe Dispute, type: :model do
  describe "validations" do
    subject { build(:dispute) }

    it { should validate_presence_of(:external_id) }
    it { should validate_uniqueness_of(:external_id) }
    it { should validate_presence_of(:amount_cents) }
    it { should validate_numericality_of(:amount_cents).only_integer.is_greater_than_or_equal_to(0) }
    it { should validate_presence_of(:currency) }
    it { should belong_to(:charge) }
  end

  describe "state machine" do
    let(:dispute) { create(:dispute) }

    it "starts in open state" do
      expect(dispute.status).to eq("open")
      expect(dispute).to be_open
    end

    it "transitions from open to needs_evidence" do
      expect(dispute.may_request_evidence?).to be true
      dispute.request_evidence!
      expect(dispute).to be_needs_evidence
    end

    it "transitions from needs_evidence to awaiting_decision" do
      dispute.update!(status: "needs_evidence")
      expect(dispute.may_submit_evidence?).to be true
      dispute.submit_evidence!
      expect(dispute).to be_awaiting_decision
    end

    it "transitions from awaiting_decision to won" do
      dispute.update!(status: "awaiting_decision")
      expect(dispute.may_win?).to be true
      dispute.win!
      expect(dispute).to be_won
      expect(dispute.closed_at).not_to be_nil
    end

    it "transitions from awaiting_decision to lost" do
      dispute.update!(status: "awaiting_decision")
      expect(dispute.may_lose?).to be true
      dispute.lose!
      expect(dispute).to be_lost
      expect(dispute.closed_at).not_to be_nil
    end

    it "allows reopening from won" do
      dispute.update!(status: "won", closed_at: Time.current)
      expect(dispute.may_reopen?).to be true
      dispute.reopen!
      expect(dispute).to be_open
      expect(dispute.closed_at).to be_nil
    end

    it "allows reopening from lost" do
      dispute.update!(status: "lost", closed_at: Time.current)
      expect(dispute.may_reopen?).to be true
      dispute.reopen!
      expect(dispute).to be_open
      expect(dispute.closed_at).to be_nil
    end

    it "does not allow reopening from open" do
      expect(dispute.may_reopen?).to be false
    end
  end

  describe "associations" do
    it { should have_many(:case_actions).dependent(:destroy) }
    it { should have_many(:evidences).dependent(:destroy) }
  end
end
