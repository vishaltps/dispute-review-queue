module Reports
  class TimeToDecisionQuery
    attr_reader :weekly_stats, :p50_data, :p90_data

    def initialize(weeks_back: 12, time_zone: "America/New_York")
      @weeks_back = weeks_back
      @time_zone = time_zone
    end

    def call
      grouped = closed_disputes.group_by { |d| d.closed_at.in_time_zone(@time_zone).beginning_of_week.to_date }

      @weekly_stats = grouped.sort_by(&:first).map do |week, disputes|
        durations = disputes.map { |d| (d.closed_at - d.opened_at) / 1.hour }.sort
        { week: week, count: durations.size, p50: percentile(durations, 50), p90: percentile(durations, 90) }
      end

      @p50_data = @weekly_stats.to_h { |s| [s[:week].strftime("%b %d"), s[:p50].round(1)] }
      @p90_data = @weekly_stats.to_h { |s| [s[:week].strftime("%b %d"), s[:p90].round(1)] }

      self
    end

    private

    def closed_disputes
      Dispute
        .where.not(opened_at: nil)
        .where.not(closed_at: nil)
        .where(closed_at: @weeks_back.weeks.ago..Time.current)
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
end
