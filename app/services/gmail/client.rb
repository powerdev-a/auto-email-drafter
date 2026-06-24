require "google/apis/gmail_v1"
require "signet/oauth_2/client"

module Gmail
  # Thin wrapper around the Gmail API that transparently refreshes the access
  # token when it has expired and persists the new token on the EmailAccount.
  class Client
    class NotConnected < StandardError; end

    GApi = Google::Apis::GmailV1

    def initialize(user)
      @user = user
      @account = user.email_account
      raise NotConnected, "No Gmail account connected" if @account.nil? || @account.access_token.blank?
    end

    def service
      @service ||= begin
        svc = GApi::GmailService.new
        svc.authorization = authorization
        svc
      end
    end

    # Returns Gmail message ids matching a search query (e.g. "in:sent").
    def list_message_ids(query:, max: 200)
      ids = []
      page_token = nil
      loop do
        result = service.list_user_messages("me", q: query, max_results: [ max - ids.size, 100 ].min, page_token: page_token)
        (result.messages || []).each { |m| ids << m.id }
        page_token = result.next_page_token
        break if page_token.nil? || ids.size >= max
      end
      ids
    end

    def get_message(id)
      service.get_user_message("me", id, format: "full")
    end

    def profile
      service.get_user_profile("me")
    end

    def create_draft(raw_rfc822, thread_id: nil)
      message = GApi::Message.new(raw: raw_rfc822, thread_id: thread_id)
      draft = GApi::Draft.new(message: message)
      service.create_user_draft("me", draft)
    end

    def update_draft(draft_id, raw_rfc822, thread_id: nil)
      message = GApi::Message.new(raw: raw_rfc822, thread_id: thread_id)
      draft = GApi::Draft.new(message: message)
      service.update_user_draft("me", draft_id, draft)
    end

    def send_raw(raw_rfc822, thread_id: nil)
      message = GApi::Message.new(raw: raw_rfc822, thread_id: thread_id)
      service.send_user_message("me", message)
    end

    private

    def authorization
      client = Signet::OAuth2::Client.new(
        token_credential_uri: "https://oauth2.googleapis.com/token",
        client_id: google_credential(:client_id),
        client_secret: google_credential(:client_secret),
        access_token: @account.access_token,
        refresh_token: @account.refresh_token,
        expires_at: @account.token_expires_at
      )

      if @account.token_expired? && @account.refresh_token.present?
        client.refresh!
        @account.update!(
          access_token: client.access_token,
          token_expires_at: client.expires_at ? Time.at(client.expires_at.to_i) : nil
        )
      end

      client
    end

    def google_credential(key)
      Rails.application.credentials.dig(:google, key) || ENV["GOOGLE_#{key.to_s.upcase}"]
    end
  end
end
