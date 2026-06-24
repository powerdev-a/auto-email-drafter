OmniAuth.config.allowed_request_methods = [ :post ]
OmniAuth.config.silence_get_warning = true

GMAIL_SCOPES = [
  "email",
  "profile",
  "https://www.googleapis.com/auth/gmail.readonly", # read threads + sent mail
  "https://www.googleapis.com/auth/gmail.compose"   # create drafts (narrower than gmail.modify)
].freeze

# Pin the redirect URI so it never depends on the browser host (localhost vs
# 127.0.0.1 vs a custom domain). Register THIS exact string in the Google Cloud
# Console under "Authorized redirect URIs".
OAUTH_REDIRECT_URI = ENV.fetch("GOOGLE_REDIRECT_URI", "http://localhost:3000/auth/google_oauth2/callback")

Rails.application.config.middleware.use OmniAuth::Builder do
  provider :google_oauth2,
    Rails.application.credentials.dig(:google, :client_id) || ENV["GOOGLE_CLIENT_ID"],
    Rails.application.credentials.dig(:google, :client_secret) || ENV["GOOGLE_CLIENT_SECRET"],
    {
      scope: GMAIL_SCOPES.join(" "),
      access_type: "offline",  # request a refresh token
      prompt: "consent",       # ensure a refresh token is returned
      include_granted_scopes: true,
      redirect_uri: OAUTH_REDIRECT_URI
    }
end
