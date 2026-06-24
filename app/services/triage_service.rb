# Decides whether an incoming email needs a reply and writes a one-line
# summary. Uses the LLM when available, with a fast heuristic fallback.
class TriageService
  NO_REPLY_HINTS = [
    "unsubscribe", "no-reply", "noreply", "newsletter", "do not reply",
    "notification", "receipt", "order confirmation", "verify your email"
  ].freeze

  def initialize(user)
    @user = user
  end

  def triage(message)
    needs = needs_reply?(message)
    summary = needs ? summarize(message) : nil
    message.update!(needs_reply: needs, summary: summary, triaged: true)
    message
  end

  private

  def needs_reply?(message)
    haystack = "#{message.from_email} #{message.subject} #{message.snippet}".downcase
    return false if NO_REPLY_HINTS.any? { |h| haystack.include?(h) }

    # A direct question or request usually wants a human reply.
    body = message.body_text.to_s
    body.include?("?") || body.match?(/\b(can you|could you|let me know|thoughts|are you able|would you|please)\b/i)
  end

  def summarize(message)
    Llm.chat(
      system: "You summarize an incoming email in one short sentence (max 14 words). Output only the sentence.",
      user: "Subject: #{message.subject}\n\n#{message.body_text.to_s.truncate(2000)}",
      temperature: 0.2
    )
  rescue => e
    Rails.logger.warn("Triage summary fell back: #{e.message}")
    message.snippet.to_s.truncate(90)
  end
end
