class SyncInboxJob < ApplicationJob
  queue_as :default

  def perform(user_id)
    user = User.find_by(id: user_id)
    return if user.nil? || user.email_account.nil?

    account = user.email_account
    account.mark_syncing!

    triage = TriageService.new(user)
    messages = Gmail::SyncService.new(user).import_incoming(limit: 50)

    messages.reject(&:triaged?).each do |message|
      triage.triage(message)
      GenerateDraftJob.perform_later(message.id) if message.reload.needs_reply?
    end

    account.mark_ready!
  rescue => e
    Rails.logger.error("SyncInboxJob(#{user_id}) failed: #{e.message}")
    user&.email_account&.mark_error!
  end
end
