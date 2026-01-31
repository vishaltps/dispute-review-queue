class Charge < ApplicationRecord
  has_many :disputes, dependent: :restrict_with_error

  validates :external_id, presence: true, uniqueness: true
  validates :amount_cents, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :currency, presence: true

  def amount_dollars
    amount_cents / 100.0
  end
end
