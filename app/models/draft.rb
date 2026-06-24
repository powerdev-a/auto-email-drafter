class Draft < ApplicationRecord
  belongs_to :user
  belongs_to :message
  has_one :draft_edit, dependent: :destroy

  after_create_commit  -> { broadcast_refresh_later_to(user) }
  after_update_commit  -> { broadcast_refresh_later_to(user) }
  after_destroy_commit -> { broadcast_refresh_later_to(user) }

  STATUSES = %w[generating pending saved sent dismissed failed].freeze

  validates :thread_id, presence: true

  scope :pending, -> { where(status: "pending") }
  scope :active, -> { where(status: %w[generating pending saved]) }
  scope :recent_first, -> { order(created_at: :desc) }

  def generating?  = status == "generating"
  def pending?     = status == "pending"
  def sent?        = status == "sent"
  def dismissed?   = status == "dismissed"
  def failed?      = status == "failed"

  # 0..100 confidence that the draft sounds like the user.
  def voice_match_percent
    return nil if voice_match_score.nil?
    (voice_match_score * 100).round
  end

  def body_for_editing
    final_body.presence || generated_body
  end
end
