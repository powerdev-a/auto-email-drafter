module Gmail
  class SyncService
    def initialize(user)
      @user = user
      @client = Gmail::Client.new(user)
    end

    # One-time (and refreshable) import of the user's sent mail. Each sent
    # message becomes a voice sample that powers in-your-voice drafting.
    def import_sent(limit: 400)
      ids = @client.list_message_ids(query: "in:sent -in:chats", max: limit)
      imported = 0
      ids.each do |id|
        attrs = Gmail::MessageParser.new(@client.get_message(id)).to_attributes
        next if attrs[:body_text].blank?

        message = upsert_message(attrs.merge(direction: "outgoing"))
        create_style_sample(message)
        imported += 1
      end
      imported
    end

    # Imports recent incoming mail for triage + drafting.
    def import_incoming(limit: 50)
      ids = @client.list_message_ids(query: "in:inbox -in:chats newer_than:14d", max: limit)
      messages = []
      ids.each do |id|
        attrs = Gmail::MessageParser.new(@client.get_message(id)).to_attributes
        next if attrs[:from_email] == @user.email_account.email # skip our own
        messages << upsert_message(attrs.merge(direction: "incoming"))
      end
      messages
    end

    private

    def upsert_message(attrs)
      message = @user.messages.find_or_initialize_by(gmail_id: attrs[:gmail_id])
      message.assign_attributes(attrs)
      message.save!
      message
    end

    def create_style_sample(message)
      return if @user.style_samples.exists?(message_id: message.id)
      sample = @user.style_samples.create!(
        message: message,
        body_text: message.body_text.truncate(4000),
        recipient_email: message.to_emails,
        token_estimate: (message.body_text.length / 4.0).ceil
      )
      EmbedStyleSampleJob.perform_later(sample.id)
    end
  end
end
