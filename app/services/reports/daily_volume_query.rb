module Reports
  class DailyVolumeQuery
    attr_reader :from, :to, :counts_by_day, :table_data

    def initialize(from: nil, to: nil, time_zone: "America/New_York")
      @from = parse_date(from, 30.days.ago.beginning_of_day)
      @to = parse_date(to, Time.current.end_of_day)
      @time_zone = time_zone
    end

    def call
      disputes = Dispute.where(opened_at: @from..@to)

      @counts_by_day = disputes.group_by_day(:opened_at, time_zone: @time_zone).count
      amounts_by_day = disputes.group_by_day(:opened_at, time_zone: @time_zone).sum(:amount_cents)

      @table_data = @counts_by_day.map do |date, count|
        { date: date, count: count, total_cents: amounts_by_day[date] || 0 }
      end

      self
    end

    private

    def parse_date(param, default)
      return default if param.blank?

      Time.zone.parse(param)
    rescue ArgumentError
      default
    end
  end
end
