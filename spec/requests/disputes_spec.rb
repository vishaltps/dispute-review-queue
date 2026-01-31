require "rails_helper"

RSpec.describe "Disputes", type: :request do
  let(:user) { create(:user, :reviewer) }

  before { sign_in(user) }

  describe "GET /disputes" do
    it "returns success" do
      get disputes_path
      expect(response).to have_http_status(:ok)
    end

    it "displays disputes" do
      dispute = create(:dispute)
      get disputes_path
      expect(response.body).to include(dispute.external_id)
    end

    it "filters by status" do
      open_dispute = create(:dispute, status: "open")
      won_dispute = create(:dispute, status: "won")

      get disputes_path(status: "open")
      expect(response.body).to include(open_dispute.external_id)
      expect(response.body).not_to include(won_dispute.external_id)
    end

    it "requires authentication" do
      reset!
      get disputes_path
      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "GET /disputes/:id" do
    let(:dispute) { create(:dispute) }

    it "returns success" do
      get dispute_path(dispute)
      expect(response).to have_http_status(:ok)
    end

    it "displays dispute details" do
      get dispute_path(dispute)
      expect(response.body).to include(dispute.external_id)
    end
  end

  describe "PATCH /disputes/:id/transition" do
    let(:dispute) { create(:dispute, status: "open") }

    it "transitions dispute state" do
      patch transition_dispute_path(dispute), params: { event: "request_evidence" }
      expect(dispute.reload.status).to eq("needs_evidence")
      expect(response).to redirect_to(dispute_path(dispute))
    end

    it "creates audit trail entry" do
      expect {
        patch transition_dispute_path(dispute), params: { event: "request_evidence" }
      }.to change(CaseAction, :count).by(1)
    end

    it "rejects invalid transitions" do
      patch transition_dispute_path(dispute), params: { event: "win" }
      expect(response).to redirect_to(dispute_path(dispute))
      expect(flash[:alert]).to eq("Cannot perform that transition")
    end

    it "rejects read_only users" do
      read_only_user = create(:user, role: "read_only")
      sign_in(read_only_user)

      patch transition_dispute_path(dispute), params: { event: "request_evidence" }
      expect(response).to redirect_to(root_path)
    end
  end
end
