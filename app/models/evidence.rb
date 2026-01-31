class Evidence < ApplicationRecord
  belongs_to :dispute
  has_one_attached :file

  validates :kind, presence: true, inclusion: { in: %w[text_note file_upload] }
end
