class OnboardingSyncJob < ApplicationJob
  queue_as :default

  # The first-run experience: learn the user's voice from sent mail, build a
  # style profile, then pull the inbox and draft replies.
  def perform(user_id)
    user = User.find_by(id: user_id)
    return if user.nil? || user.email_account.nil?

    account = user.email_account
    account.mark_syncing!

    Gmail::SyncService.new(user).import_sent(limit: 400)
    Voice::ProfileBuilder.new(user).build!
    account.update!(voice_trained_at: Time.current)
    user.update!(onboarded_at: Time.current)

    account.mark_ready!

    # Now triage the inbox and start drafting.
    SyncInboxJob.perform_later(user.id)
  rescue => e
    Rails.logger.error("OnboardingSyncJob(#{user_id}) failed: #{e.message}")
    user&.email_account&.mark_error!
  end
end
