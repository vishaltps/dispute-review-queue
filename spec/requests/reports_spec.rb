require "rails_helper"

RSpec.describe "Reports", type: :request do
  let(:user) { create(:user, :reviewer) }

  before { sign_in(user) }

  describe "GET /reports/daily_volume" do
    it "returns success" do
      get reports_daily_volume_path
      expect(response).to have_http_status(:ok)
    end

    it "displays dispute counts" do
      create(:dispute, opened_at: 1.day.ago)
      create(:dispute, opened_at: 1.day.ago)
      create(:dispute, opened_at: 2.days.ago)

      get reports_daily_volume_path
      expect(response.body).to include("Daily Dispute Volume")
    end

    it "filters by date range" do
      create(:dispute, opened_at: 10.days.ago)
      create(:dispute, opened_at: 60.days.ago)

      get reports_daily_volume_path(from: 15.days.ago.strftime("%Y-%m-%d"), to: Date.today.strftime("%Y-%m-%d"))
      expect(response).to have_http_status(:ok)
    end

    it "responds with JSON" do
      create(:dispute, opened_at: 1.day.ago)

      get reports_daily_volume_path(format: :json)
      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include("application/json")

      data = JSON.parse(response.body)
      expect(data).to be_an(Array)
      expect(data.first).to have_key("date")
      expect(data.first).to have_key("count")
      expect(data.first).to have_key("total_cents")
    end

    it "requires authentication" do
      reset!
      get reports_daily_volume_path
      expect(response).to redirect_to(new_session_path)
    end
  end

  describe "GET /reports/time_to_decision" do
    it "returns success" do
      get reports_time_to_decision_path
      expect(response).to have_http_status(:ok)
    end

    it "displays resolved dispute stats" do
      create(:dispute, opened_at: 3.days.ago, closed_at: 1.day.ago, status: "won")

      get reports_time_to_decision_path
      expect(response.body).to include("Time to Decision")
    end

    it "handles no resolved disputes" do
      get reports_time_to_decision_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("No resolved disputes")
    end

    it "responds with JSON" do
      create(:dispute, opened_at: 3.days.ago, closed_at: 1.day.ago, status: "won")

      get reports_time_to_decision_path(format: :json)
      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include("application/json")

      data = JSON.parse(response.body)
      expect(data).to be_an(Array)
      expect(data.first).to have_key("week")
      expect(data.first).to have_key("p50")
      expect(data.first).to have_key("p90")
    end

    it "requires authentication" do
      reset!
      get reports_time_to_decision_path
      expect(response).to redirect_to(new_session_path)
    end
  end
end
