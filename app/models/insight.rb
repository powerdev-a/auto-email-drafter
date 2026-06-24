class Insight < ApplicationRecord
  belongs_to :user

  # Rough estimate: a from-scratch reply costs ~4 minutes; reviewing a draft ~1.
  MINUTES_SAVED_PER_DRAFT = 3

  def self.record_sent!(user, sent_at: Time.current)
    period = sent_at.to_date.beginning_of_week
    insight = find_or_create_by!(user: user, period_start: period)
    insight.increment!(:drafts_sent)
    insight.increment!(:emails_handled)
    insight.increment!(:time_saved_minutes, MINUTES_SAVED_PER_DRAFT)
    insight
  end

  def time_saved_hours
    (time_saved_minutes / 60.0).round(1)
  end
end
