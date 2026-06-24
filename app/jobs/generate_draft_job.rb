class GenerateDraftJob < ApplicationJob
  queue_as :default

  def perform(message_id, instruction = nil)
    message = Message.find_by(id: message_id)
    return if message.nil? || !message.needs_reply?

    user = message.user
    draft = user.drafts.find_or_initialize_by(message_id: message.id)
    draft.thread_id = message.thread_id
    draft.status = "generating"
    draft.save!

    result = DraftComposer.new(user).compose(message, instruction: instruction)

    draft.assign_attributes(
      generated_body: result[:generated_body],
      examples_used: result[:examples_used],
      voice_match_score: result[:voice_match_score],
      model: result[:model],
      status: "pending"
    )
    draft.save!

    # Best-effort mirror into the user's Gmail Drafts folder.
    begin
      Gmail::DraftWriter.new(user).upsert_draft(draft)
    rescue => e
      Rails.logger.warn("Mirror to Gmail drafts failed: #{e.message}")
    end
  rescue => e
    Rails.logger.error("GenerateDraftJob(#{message_id}) failed: #{e.message}")
    draft&.update(status: "failed", error_message: e.message.truncate(500))
  end
end
