class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  ROLES = %w[admin reviewer read_only].freeze

  validates :role, presence: true, inclusion: { in: ROLES }
  validates :time_zone, presence: true

  def admin?
    role == "admin"
  end

  def reviewer?
    role == "reviewer"
  end

  def read_only?
    role == "read_only"
  end

  def can_manage_disputes?
    admin? || reviewer?
  end

  def can_manage_users?
    admin?
  end
end
