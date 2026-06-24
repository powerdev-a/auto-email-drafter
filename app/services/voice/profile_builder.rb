module Voice
  # Derives observable style traits from the user's sent mail so we can both
  # show the user what we've learned and steer the model. Cheap heuristics on
  # purpose: transparent and fast.
  class ProfileBuilder
    GREETINGS = %w[hi hey hello dear greetings].freeze
    SIGNOFFS = [ "best", "thanks", "cheers", "regards", "best regards", "kind regards", "thank you", "talk soon", "warmly", "sincerely" ].freeze

    def initialize(user)
      @user = user
    end

    def build!
      samples = @user.style_samples.where.not(body_text: nil).limit(500).to_a
      return if samples.empty?

      profile = @user.style_profile || @user.build_style_profile
      profile.avg_word_count = avg_word_count(samples)
      profile.common_greeting = most_common(samples.map { |s| detect_greeting(s.body_text) }.compact)
      profile.common_signoff = most_common(samples.map { |s| detect_signoff(s.body_text) }.compact)
      profile.formality = infer_formality(profile)
      profile.samples_count = samples.size
      profile.notes = compose_notes(profile)
      profile.save!
      profile
    end

    private

    def avg_word_count(samples)
      counts = samples.map { |s| s.body_text.split(/\s+/).size }
      (counts.sum.to_f / counts.size).round
    end

    def detect_greeting(body)
      first = body.to_s.strip.lines.first.to_s.strip
      word = first.split(/[\s,!]/).first.to_s.downcase
      GREETINGS.include?(word) ? word.capitalize : nil
    end

    def detect_signoff(body)
      lines = body.to_s.strip.lines.map(&:strip).reject(&:blank?)
      tail = lines.last(3).map(&:downcase)
      SIGNOFFS.find { |s| tail.any? { |line| line == s || line == "#{s}," } }&.split&.map(&:capitalize)&.join(" ")
    end

    def infer_formality(profile)
      g = profile.common_greeting.to_s.downcase
      return "casual" if %w[hey hi].include?(g)
      return "formal" if %w[dear greetings].include?(g)
      "neutral"
    end

    def most_common(values)
      return nil if values.empty?
      values.tally.max_by { |_, count| count }&.first
    end

    def compose_notes(profile)
      parts = []
      parts << "Writes roughly #{profile.avg_word_count}-word replies." if profile.avg_word_count
      parts << "Usually opens with \u201C#{profile.common_greeting}\u201D." if profile.common_greeting
      parts << "Usually signs off with \u201C#{profile.common_signoff}\u201D." if profile.common_signoff
      parts << "Overall tone is #{profile.formality}." if profile.formality
      parts.join(" ")
    end
  end
end
