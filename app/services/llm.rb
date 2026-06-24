# Provider-agnostic entry point for language-model calls.
#
# The rest of the app only talks to `Llm.chat` and `Llm.embed`. Swapping
# providers (OpenAI, Anthropic, local) is a matter of adding an adapter and
# pointing LLM_PROVIDER at it. When no API key is configured we fall back to a
# fully offline adapter so the product is runnable end-to-end in development.
module Llm
  EMBEDDING_DIMENSIONS = 1536

  module_function

  def adapter
    @adapter ||= build_adapter
  end

  # Allow tests/console to override.
  def adapter=(value)
    @adapter = value
  end

  def chat(system:, user:, **opts)
    adapter.chat(system: system, user: user, **opts)
  end

  def embed(text)
    adapter.embed(text)
  end

  def provider_name
    adapter.class.name.demodulize.sub("Adapter", "")
  end

  def build_adapter
    provider = ENV["LLM_PROVIDER"].presence ||
               Rails.application.credentials.dig(:llm, :provider).presence ||
               "openai"

    case provider.to_s
    when "openai"
      key = openai_key
      key.present? ? Llm::OpenaiAdapter.new(api_key: key) : Llm::FallbackAdapter.new
    when "fallback", "offline"
      Llm::FallbackAdapter.new
    else
      Llm::FallbackAdapter.new
    end
  end

  def openai_key
    ENV["OPENAI_API_KEY"].presence || Rails.application.credentials.dig(:openai, :api_key)
  end
end
