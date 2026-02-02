class DisputePresenter
  include ActionView::Helpers::NumberHelper
  include ActionView::Helpers::DateHelper

  delegate :external_id, :status, :currency, :charge, :opened_at,
           :closed_at, :updated_at, :created_at, :amount_dollars, to: :@dispute

  def initialize(dispute)
    @dispute = dispute
  end

  def formatted_amount
    "#{number_to_currency(amount_dollars)} #{currency.upcase}"
  end

  def formatted_amount_short
    number_to_currency(amount_dollars)
  end

  def opened_date
    opened_at&.strftime("%b %d, %Y at %H:%M %Z") || "—"
  end

  def closed_date
    closed_at&.strftime("%b %d, %Y at %H:%M %Z") || "—"
  end

  def opened_short
    opened_at&.strftime("%b %d, %Y %H:%M") || "—"
  end

  def time_in_state
    time_ago_in_words(updated_at)
  end

  def time_since_created
    "#{time_ago_in_words(created_at)} ago"
  end
end
