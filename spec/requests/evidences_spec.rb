require "rails_helper"

RSpec.describe "Evidences", type: :request do
  let(:user) { create(:user, :reviewer) }
  let(:dispute) { create(:dispute) }

  before { sign_in(user) }

  describe "GET /disputes/:dispute_id/evidences/new" do
    it "returns success" do
      get new_dispute_evidence_path(dispute)
      expect(response).to have_http_status(:ok)
    end

    it "rejects read_only users" do
      read_only_user = create(:user, role: "read_only")
      sign_in(read_only_user)

      get new_dispute_evidence_path(dispute)
      expect(response).to redirect_to(root_path)
    end
  end

  describe "POST /disputes/:dispute_id/evidences" do
    context "with text note" do
      let(:valid_params) do
        {
          evidence: {
            kind: "text_note",
            metadata: { content: "This is evidence supporting our case." }
          }
        }
      end

      it "creates evidence" do
        expect {
          post dispute_evidences_path(dispute), params: valid_params
        }.to change(Evidence, :count).by(1)
      end

      it "creates audit trail entry" do
        expect {
          post dispute_evidences_path(dispute), params: valid_params
        }.to change(CaseAction, :count).by(1)
      end

      it "redirects to dispute" do
        post dispute_evidences_path(dispute), params: valid_params
        expect(response).to redirect_to(dispute_path(dispute))
      end
    end

    context "with file upload" do
      let(:file) { fixture_file_upload("test.txt", "text/plain") }
      let(:valid_params) do
        {
          evidence: {
            kind: "file_upload",
            file: file
          }
        }
      end

      it "creates evidence with file" do
        expect {
          post dispute_evidences_path(dispute), params: valid_params
        }.to change(Evidence, :count).by(1)

        evidence = Evidence.last
        expect(evidence.kind).to eq("file_upload")
        expect(evidence.file).to be_attached
      end
    end

    context "with invalid params" do
      it "rejects missing kind" do
        post dispute_evidences_path(dispute), params: { evidence: { kind: "" } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end
end
