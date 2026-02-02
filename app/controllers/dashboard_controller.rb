class DashboardController < ApplicationController
  def index
    stats = Dashboard::StatsQuery.new.call

    @status_counts   = stats.status_counts
    @total_disputes  = stats.total_disputes
    @open_disputes   = stats.open_disputes
    @recent_disputes = stats.recent_disputes
  end
end
