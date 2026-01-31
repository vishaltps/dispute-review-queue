class CaseAction < ApplicationRecord
  belongs_to :dispute

  validates :action, presence: true
  validates :actor, presence: true
end
