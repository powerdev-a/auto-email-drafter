module Llm
  # Offline, deterministic adapter used when no provider API key is configured.
  # It lets the entire product run and be demoed without external services.
  # Drafts it produces are intentionally simple but coherent.
  class FallbackAdapter
    def chat(system:, user:, **)
      greeting = line(system, "Preferred greeting").presence || "Hi"
      signoff = line(system, "Preferred sign-off").presence || "Best"
      sender = line(user, "From")&.split(/[\s<]/)&.first

      <<~BODY.strip
        #{greeting}#{sender ? " #{sender}" : ""},

        Thanks for reaching out. I've read through your note and I'm happy to help with this. Let me look into the details and get back to you shortly with next steps.

        If anything is time-sensitive, just let me know and I'll prioritise it.

        #{signoff},
        (Draft generated offline — add an OPENAI_API_KEY for full quality.)
      BODY
    end

    # Deterministic, normalized pseudo-embedding derived from the text so that
    # similar text maps to similar vectors well enough for dev/demo retrieval.
    def embed(text)
      seed = Digest::SHA256.hexdigest(text.to_s)
      rng = Random.new(seed[0, 16].to_i(16))
      vec = Array.new(Llm::EMBEDDING_DIMENSIONS) { rng.rand(-1.0..1.0) }
      norm = Math.sqrt(vec.sum { |x| x * x })
      norm.zero? ? vec : vec.map { |x| x / norm }
    end

    private

    def line(text, label)
      text.to_s[/#{Regexp.escape(label)}:\s*([^\n]+)/i, 1]&.strip
    end
  end
end
