class ReportsController < ApplicationController
  def daily_volume
    query = Reports::DailyVolumeQuery.new(
      from: params[:from],
      to: params[:to],
      time_zone: current_time_zone
    ).call

    @counts_by_day = query.counts_by_day
    @table_data    = query.table_data
    @from          = query.from
    @to            = query.to

    respond_to do |format|
      format.html
      format.json { render json: @table_data }
    end
  end

  def time_to_decision
    query = Reports::TimeToDecisionQuery.new(
      weeks_back: (params[:weeks] || 12).to_i,
      time_zone: current_time_zone
    ).call

    @weekly_stats = query.weekly_stats
    @p50_data     = query.p50_data
    @p90_data     = query.p90_data

    respond_to do |format|
      format.html
      format.json { render json: @weekly_stats }
    end
  end

  private

  def current_time_zone
    Current.user&.time_zone || "America/New_York"
  end
end
