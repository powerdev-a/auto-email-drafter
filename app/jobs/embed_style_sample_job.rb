class EmbedStyleSampleJob < ApplicationJob
  queue_as :default

  def perform(sample_id)
    sample = StyleSample.find_by(id: sample_id)
    return if sample.nil? || sample.body_text.blank?

    sample.update!(embedding: Llm.embed(sample.body_text))
  rescue => e
    Rails.logger.error("EmbedStyleSampleJob(#{sample_id}) failed: #{e.message}")
  end
end
