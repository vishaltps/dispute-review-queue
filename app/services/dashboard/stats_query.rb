module Dashboard
  class StatsQuery
    ACTIVE_STATUSES = %w[open needs_evidence awaiting_decision].freeze
    RECENT_LIMIT = 5

    attr_reader :status_counts, :total_disputes, :open_disputes, :recent_disputes

    def call
      @status_counts = Dispute.group(:status).count
      @total_disputes = Dispute.count
      @open_disputes = Dispute.where(status: ACTIVE_STATUSES).count
      @recent_disputes = Dispute.includes(:charge).order(created_at: :desc).limit(RECENT_LIMIT)

      self
    end
  end
end
