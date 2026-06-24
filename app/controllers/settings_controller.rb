class SettingsController < AuthenticatedController
  def show
    @account = current_user.email_account
  end

  def sync
    if current_user.email_account&.access_token.present?
      SyncInboxJob.perform_later(current_user.id)
      redirect_to settings_path, notice: "Syncing your inbox now \u2014 new drafts will appear shortly."
    else
      redirect_to settings_path, alert: "Connect your Google account first."
    end
  end

  def disconnect
    current_user.email_account&.destroy
    redirect_to settings_path, notice: "Disconnected. We've stopped syncing and removed your tokens."
  end
end
