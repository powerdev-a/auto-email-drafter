class VoiceController < AuthenticatedController
  def show
    @profile = current_user.style_profile
    @samples_count = current_user.style_samples.count
    @recent_edits = current_user.draft_edits.order(created_at: :desc).limit(8)
    @avg_edit_distance = current_user.draft_edits.average(:edit_distance)&.round(2)
    @account = current_user.email_account
  end
end
