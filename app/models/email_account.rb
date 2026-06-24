class EmailAccount < ApplicationRecord
  belongs_to :user

  encrypts :access_token
  encrypts :refresh_token

  after_update_commit -> { broadcast_refresh_later_to(user) }

  validates :email, presence: true

  SYNC_STATUSES = %w[pending syncing ready error].freeze

  def token_expired?
    token_expires_at.present? && token_expires_at <= Time.current
  end

  def mark_syncing!
    update!(sync_status: "syncing")
  end

  def mark_ready!
    update!(sync_status: "ready", last_synced_at: Time.current)
  end

  def mark_error!
    update!(sync_status: "error")
  end
end
