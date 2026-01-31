class DashboardController < ApplicationController
  def index
    @status_counts = Dispute.group(:status).count
    @total_disputes = Dispute.count
    @open_disputes = Dispute.where(status: %w[open needs_evidence awaiting_decision]).count
    @recent_disputes = Dispute.includes(:charge).order(created_at: :desc).limit(5)
  end
end
