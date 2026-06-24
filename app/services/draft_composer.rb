# Orchestrates the core magic: take an incoming email, retrieve how the user
# normally writes, and produce a reply in their voice. Returns a hash the job
# persists onto the Draft.
class DraftComposer
  def initialize(user)
    @user = user
    @profile = user.style_profile
    @retriever = Voice::Retriever.new(user)
  end

  def compose(incoming_message, instruction: nil)
    query = "#{incoming_message.subject}\n\n#{incoming_message.body_text}"
    examples = @retriever.similar_samples(query, limit: 4)

    body = Llm.chat(
      system: system_prompt(examples),
      user: user_prompt(incoming_message, instruction),
      temperature: 0.5
    )

    {
      generated_body: body,
      examples_used: examples.size,
      voice_match_score: voice_match_score(examples),
      model: Llm.provider_name
    }
  end

  private

  def system_prompt(examples)
    notes = @profile&.notes.presence || "No strong style learned yet; keep it warm, concise and human."
    greeting = @profile&.common_greeting.presence || "Hi"
    signoff = @profile&.common_signoff.presence || "Best"

    <<~PROMPT
      You are the email ghostwriter for #{@user.display_name}. Write a reply that
      sounds exactly like them \u2014 not like a generic AI assistant.

      THEIR STYLE NOTES:
      #{notes}
      Preferred greeting: #{greeting}
      Preferred sign-off: #{signoff}

      HERE ARE REAL EXAMPLES OF HOW THEY WRITE (match this voice, length and tone):
      #{format_examples(examples)}

      RULES:
      - Mirror their tone, sentence length and formality from the examples.
      - Be genuinely helpful and specific to the incoming email.
      - Do not invent facts, commitments, names, dates or numbers.
      - Output only the email body. No subject line, no quoted thread, no commentary.
    PROMPT
  end

  def user_prompt(message, instruction = nil)
    extra = instruction.present? ? "\nADJUSTMENT FOR THIS DRAFT: #{instruction}\n" : ""
    <<~PROMPT
      INCOMING EMAIL
      From: #{message.sender_label}
      Subject: #{message.subject}

      #{message.body_text.to_s.truncate(4000)}
      #{extra}
      Write #{@user.display_name}'s reply now.
    PROMPT
  end

  def format_examples(examples)
    return "(none yet)" if examples.empty?
    examples.each_with_index.map do |s, i|
      "Example #{i + 1}:\n#{s.body_text.to_s.truncate(700)}"
    end.join("\n\n---\n\n")
  end

  # Confidence is a function of how much real material we had to anchor on.
  def voice_match_score(examples)
    base = examples.empty? ? 0.4 : (0.55 + (examples.size * 0.1))
    base += 0.05 if @profile&.notes.present?
    [ base, 0.98 ].min.round(2)
  end
end
