module MoneyAmount
  extend ActiveSupport::Concern

  included do
    validates :amount_cents, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
    validates :currency, presence: true
  end

  def amount_dollars
    amount_cents / 100.0
  end
end
