class Dispute < ApplicationRecord
  include AASM
  include MoneyAmount

  belongs_to :charge
  has_many :case_actions, dependent: :destroy
  has_many :evidences, dependent: :destroy

  validates :external_id, presence: true, uniqueness: true

  aasm column: :status do
    state :open, initial: true
    state :needs_evidence
    state :awaiting_decision
    state :won
    state :lost

    event :request_evidence do
      transitions from: :open, to: :needs_evidence
    end

    event :submit_evidence do
      transitions from: :needs_evidence, to: :awaiting_decision
    end

    event :win do
      transitions from: :awaiting_decision, to: :won
      after do
        update!(closed_at: Time.current)
      end
    end

    event :lose do
      transitions from: :awaiting_decision, to: :lost
      after do
        update!(closed_at: Time.current)
      end
    end

    event :reopen do
      transitions from: [:won, :lost], to: :open
      after do
        update!(closed_at: nil)
      end
    end
  end
end
