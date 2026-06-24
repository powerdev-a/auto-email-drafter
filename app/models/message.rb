class Message < ApplicationRecord
  belongs_to :user
  has_many :drafts, dependent: :destroy

  enum :direction, { incoming: "incoming", outgoing: "outgoing" }, prefix: true

  validates :gmail_id, presence: true, uniqueness: { scope: :user_id }
  validates :thread_id, presence: true

  scope :needs_reply, -> { where(needs_reply: true) }
  scope :untriaged, -> { where(triaged: false) }
  scope :recent_first, -> { order(message_date: :desc) }

  def latest_draft
    drafts.order(created_at: :desc).first
  end

  def sender_label
    from_name.presence || from_email
  end
end
