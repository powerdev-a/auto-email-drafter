class SessionsController < ApplicationController
  # The sign-in landing page is public.
  def new
    redirect_to today_path if signed_in?
  end

  def create
    auth = request.env["omniauth.auth"]
    return redirect_to(sign_in_path, alert: "Sign in was cancelled.") if auth.blank?

    user = User.from_google(auth)
    connect_email_account(user, auth)
    sign_in(user)

    # Kick off the one-time voice-learning import in the background.
    OnboardingSyncJob.perform_later(user.id) if user.email_account&.access_token.present?

    redirect_to today_path, notice: "Welcome, #{user.display_name}. I'm learning your voice now."
  end

  def failure
    redirect_to sign_in_path, alert: "We couldn't connect your Google account. Please try again."
  end

  # Development-only: sign in as the seeded demo user to explore the UI.
  def demo
    return redirect_to(sign_in_path) unless Rails.env.development?
    user = User.find_by(email: "demo@autodraft.app")
    return redirect_to(sign_in_path, alert: "Run bin/rails db:seed first.") if user.nil?
    sign_in(user)
    target = params[:to].to_s
    allowed = [ today_path, threads_path, voice_path, insights_path, settings_path ]
    redirect_to(allowed.include?(target) ? target : today_path, notice: "Signed in as the demo user.")
  end

  def destroy
    sign_out
    redirect_to sign_in_path, notice: "Signed out. Your drafts are safe."
  end

  private

  def connect_email_account(user, auth)
    creds = auth.credentials
    account = user.email_account || user.build_email_account
    account.provider = "gmail"
    account.email = auth.info.email
    account.access_token = creds.token
    account.refresh_token = creds.refresh_token if creds.refresh_token.present?
    account.token_expires_at = creds.expires_at ? Time.at(creds.expires_at) : nil
    account.sync_status = "pending"
    account.save!
  end
end
