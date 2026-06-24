module Voice
  # Finds the user's most stylistically-similar past replies for a given
  # incoming email, using pgvector nearest-neighbor search.
  class Retriever
    def initialize(user)
      @user = user
    end

    def similar_samples(query_text, limit: 4)
      embedding = Llm.embed(query_text)
      return fallback_samples(limit) if embedding.blank?

      @user.style_samples
           .where.not(embedding: nil)
           .nearest_neighbors(:embedding, embedding, distance: "cosine")
           .limit(limit)
           .to_a
    rescue => e
      Rails.logger.warn("Retriever fell back: #{e.message}")
      fallback_samples(limit)
    end

    private

    def fallback_samples(limit)
      @user.style_samples.order(created_at: :desc).limit(limit).to_a
    end
  end
end
