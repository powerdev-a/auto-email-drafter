class DraftEdit < ApplicationRecord
  belongs_to :user
  belongs_to :draft

  validates :generated_body, :final_body, presence: true

  before_validation :compute_edit_distance, on: :create

  # A coarse 0.0 (sent untouched) .. 1.0 (fully rewritten) signal that tells
  # us how much the user reshaped our draft. This is the weekly-improvement
  # signal that powers the "gets better every week" promise.
  def compute_edit_distance
    return if generated_body.blank? || final_body.blank?

    a = generated_body.split(/\s+/)
    b = final_body.split(/\s+/)
    return self.edit_distance = 0.0 if a == b

    longer = [ a.length, b.length ].max
    return self.edit_distance = 0.0 if longer.zero?

    common = (a & b).length
    self.edit_distance = (1.0 - (common.to_f / longer)).round(3)
  end
end
