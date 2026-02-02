module Disputes
  class ListQuery
    def initialize(status: nil)
      @status = status
    end

    def call
      scope = Dispute.includes(:charge).order(opened_at: :desc)
      scope = scope.where(status: @status) if @status.present?
      scope
    end
  end
end
