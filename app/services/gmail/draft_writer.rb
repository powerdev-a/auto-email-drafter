require "mail"

module Gmail
  # Builds a properly-threaded RFC822 reply and writes it to Gmail (as a draft
  # or a sent message). Drafts are always written to the user's own Drafts
  # folder so they can also review/send from Gmail directly.
  class DraftWriter
    def initialize(user)
      @user = user
      @client = Gmail::Client.new(user)
    end

    def upsert_draft(draft)
      raw = build_raw(draft)
      result =
        if draft.gmail_draft_id.present?
          @client.update_draft(draft.gmail_draft_id, raw, thread_id: draft.thread_id)
        else
          @client.create_draft(raw, thread_id: draft.thread_id)
        end
      draft.update!(gmail_draft_id: result.id)
      result
    end

    def send_reply(draft)
      raw = build_raw(draft)
      @client.send_raw(raw, thread_id: draft.thread_id)
    end

    private

    def build_raw(draft)
      incoming = draft.message
      account_email = @user.email_account.email

      mail = Mail.new
      mail.from = account_email
      mail.to = incoming.from_email
      mail.subject = reply_subject(incoming.subject)
      mail.in_reply_to = incoming.rfc822_message_id if incoming.rfc822_message_id.present?
      mail.references = incoming.rfc822_message_id if incoming.rfc822_message_id.present?
      mail.body = draft.body_for_editing.to_s

      Base64.urlsafe_encode64(mail.to_s)
    end

    def reply_subject(subject)
      subject = subject.to_s
      subject =~ /\Are:/i ? subject : "Re: #{subject}"
    end
  end
end
