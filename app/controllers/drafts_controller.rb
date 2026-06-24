class DraftsController < AuthenticatedController
  before_action :set_draft

  # Autosave edits the user makes in the inline editor.
  def update
    @draft.update(final_body: params.dig(:draft, :final_body))
    head :no_content
  end

  def send_now
    final = params.dig(:draft, :final_body).presence || @draft.body_for_editing
    @draft.update!(final_body: final)

    Gmail::DraftWriter.new(current_user).send_reply(@draft)
    capture_edit(@draft)
    @draft.update!(status: "sent", sent_at: Time.current)
    Insight.record_sent!(current_user)

    respond_to do |format|
      format.html { redirect_to today_path, notice: "Sent \u2014 in your voice. Nice work." }
      format.turbo_stream { flash.now[:notice] = "Sent." }
    end
  rescue => e
    Rails.logger.error("send_now failed: #{e.message}")
    redirect_to today_path, alert: "Couldn't send that one. Saved it to your Gmail drafts instead."
  end

  def save_to_gmail
    final = params.dig(:draft, :final_body).presence || @draft.body_for_editing
    @draft.update!(final_body: final)
    Gmail::DraftWriter.new(current_user).upsert_draft(@draft)
    @draft.update!(status: "saved")
    redirect_to today_path, notice: "Saved to your Gmail drafts."
  rescue => e
    Rails.logger.error("save_to_gmail failed: #{e.message}")
    redirect_to today_path, alert: "Couldn't reach Gmail just now."
  end

  def dismiss
    @draft.update!(status: "dismissed")
    redirect_to today_path, notice: "Dismissed. I'll keep learning."
  end

  def regenerate
    @draft.update!(status: "generating")
    GenerateDraftJob.perform_later(@draft.message_id, params[:instruction].presence)
    redirect_to today_path, notice: "Rewriting that draft…"
  end

  private

  def set_draft
    @draft = current_user.drafts.find(params[:id])
  end

  def capture_edit(draft)
    return if draft.generated_body.blank? || draft.final_body.blank?
    draft.create_draft_edit!(
      user: current_user,
      generated_body: draft.generated_body,
      final_body: draft.final_body
    )
  end
end
