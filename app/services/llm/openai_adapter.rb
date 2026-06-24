module Llm
  class OpenaiAdapter
    CHAT_MODEL = ENV.fetch("OPENAI_CHAT_MODEL", "gpt-4o-mini")
    EMBEDDING_MODEL = ENV.fetch("OPENAI_EMBEDDING_MODEL", "text-embedding-3-small")
    BASE_URL = "https://api.openai.com/v1"

    def initialize(api_key:)
      @api_key = api_key
    end

    def chat(system:, user:, temperature: 0.5)
      resp = connection.post("chat/completions") do |req|
        req.body = {
          model: CHAT_MODEL,
          temperature: temperature,
          messages: [
            { role: "system", content: system },
            { role: "user", content: user }
          ]
        }.to_json
      end
      raise "OpenAI chat error #{resp.status}: #{resp.body}" unless resp.success?
      JSON.parse(resp.body).dig("choices", 0, "message", "content").to_s.strip
    end

    def embed(text)
      resp = connection.post("embeddings") do |req|
        req.body = { model: EMBEDDING_MODEL, input: text.to_s.truncate(8000) }.to_json
      end
      raise "OpenAI embed error #{resp.status}: #{resp.body}" unless resp.success?
      JSON.parse(resp.body).dig("data", 0, "embedding")
    end

    private

    def connection
      @connection ||= Faraday.new(url: BASE_URL) do |f|
        f.headers["Authorization"] = "Bearer #{@api_key}"
        f.headers["Content-Type"] = "application/json"
        f.options.timeout = 60
        f.adapter Faraday.default_adapter
      end
    end
  end
end
