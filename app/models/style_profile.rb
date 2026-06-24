class StyleProfile < ApplicationRecord
  belongs_to :user

  FORMALITIES = %w[casual neutral formal].freeze

  def summary_line
    parts = []
    parts << "#{avg_word_count}-word replies" if avg_word_count.present?
    parts << formality if formality.present?
    parts << "signs off \u201C#{common_signoff}\u201D" if common_signoff.present?
    parts.join(" \u00B7 ").presence || "Still learning your voice"
  end
end
