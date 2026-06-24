class User < ApplicationRecord
  has_one :email_account, dependent: :destroy
  has_one :style_profile, dependent: :destroy
  has_many :messages, dependent: :destroy
  has_many :style_samples, dependent: :destroy
  has_many :drafts, dependent: :destroy
  has_many :draft_edits, dependent: :destroy
  has_many :insights, dependent: :destroy

  validates :email, presence: true, uniqueness: true
  validates :google_uid, presence: true, uniqueness: true

  def self.from_google(auth)
    user = find_or_initialize_by(google_uid: auth.uid)
    user.email = auth.info.email
    user.name = auth.info.name
    user.avatar_url = auth.info.image
    user.save!
    user
  end

  def display_name
    name.presence || email.split("@").first
  end

  def onboarded?
    onboarded_at.present?
  end

  def voice_ready?
    style_profile&.samples_count.to_i.positive?
  end
end
