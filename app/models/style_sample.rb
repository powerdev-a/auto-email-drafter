class StyleSample < ApplicationRecord
  has_neighbors :embedding

  belongs_to :user
  belongs_to :message, optional: true

  validates :body_text, presence: true

  def embedded?
    embedding.present?
  end
end
