class Charge < ApplicationRecord
  include MoneyAmount

  has_many :disputes, dependent: :restrict_with_error

  validates :external_id, presence: true, uniqueness: true
end
