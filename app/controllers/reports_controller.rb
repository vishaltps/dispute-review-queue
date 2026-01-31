class ReportsController < ApplicationController
  def daily_volume
    from = parse_date(params[:from], 30.days.ago.beginning_of_day)
    to = parse_date(params[:to], Time.current.end_of_day)
    tz = Current.user&.time_zone || "America/New_York"

    disputes = Dispute.where(opened_at: from..to)

    @counts_by_day = disputes.group_by_day(:opened_at, time_zone: tz).count
    @amounts_by_day = disputes.group_by_day(:opened_at, time_zone: tz).sum(:amount_cents)

    @table_data = @counts_by_day.map do |date, count|
      {
        date: date,
        count: count,
        total_cents: @amounts_by_day[date] || 0
      }
    end

    @from = from
    @to = to

    respond_to do |format|
      format.html
      format.json { render json: @table_data }
    end
  end

  def time_to_decision
    tz = Current.user&.time_zone || "America/New_York"
    weeks_back = (params[:weeks] || 12).to_i

    closed_disputes = Dispute
      .where.not(opened_at: nil)
      .where.not(closed_at: nil)
      .where(closed_at: weeks_back.weeks.ago..Time.current)

    # Group by week of closure and compute p50/p90 durations in hours
    grouped = closed_disputes.group_by { |d| d.closed_at.in_time_zone(tz).beginning_of_week.to_date }

    @weekly_stats = grouped.sort_by(&:first).map do |week, disputes|
      durations = disputes.map { |d| (d.closed_at - d.opened_at) / 1.hour }.sort
      {
        week: week,
        count: durations.size,
        p50: percentile(durations, 50),
        p90: percentile(durations, 90)
      }
    end

    @p50_data = @weekly_stats.to_h { |s| [s[:week].strftime("%b %d"), s[:p50].round(1)] }
    @p90_data = @weekly_stats.to_h { |s| [s[:week].strftime("%b %d"), s[:p90].round(1)] }

    respond_to do |format|
      format.html
      format.json { render json: @weekly_stats }
    end
  end

  private

  def parse_date(param, default)
    return default if param.blank?
    Time.zone.parse(param)
  rescue ArgumentError
    default
  end

  def percentile(sorted_array, p)
    return 0 if sorted_array.empty?
    return sorted_array.first if sorted_array.size == 1

    rank = (p / 100.0) * (sorted_array.size - 1)
    lower = sorted_array[rank.floor]
    upper = sorted_array[rank.ceil]
    lower + (upper - lower) * (rank - rank.floor)
  end
end
