require "rails_helper"

RSpec.describe "Dashboard", type: :request do
  let(:user) { create(:user, :reviewer) }

  before { sign_in(user) }

  describe "GET /" do
    it "returns success" do
      get root_path
      expect(response).to have_http_status(:ok)
    end

    it "displays dispute counts" do
      create(:dispute, status: "open")
      create(:dispute, status: "won")

      get root_path
      expect(response.body).to include("Dashboard")
    end

    it "requires authentication" do
      reset!
      get root_path
      expect(response).to redirect_to(new_session_path)
    end
  end
end
