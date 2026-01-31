class WebhookEvent < ApplicationRecord
  validates :external_id, presence: true, uniqueness: { scope: :event_type }
  validates :event_type, presence: true
  validates :occurred_at, presence: true

  scope :pending, -> { where(status: "pending") }
  scope :processed, -> { where(status: "processed") }
  scope :failed, -> { where(status: "failed") }

  def mark_processed!
    update!(status: "processed", processed_at: Time.current)
  end

  def mark_failed!(message)
    update!(status: "failed", error_message: message)
  end
end
