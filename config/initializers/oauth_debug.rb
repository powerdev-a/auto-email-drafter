# #region agent log
# DEBUG (session e529b7): captures the EXACT redirect_uri the app sends to Google
# during the OmniAuth request phase, plus request host/port, to diagnose
# redirect_uri_mismatch. Remove after debugging.
require "uri"
require "json"

class OauthRedirectDebugLogger
  LOG_PATH = "/Volumes/Work/Projects/Auto-email-draft/.cursor/debug-e529b7.log"

  def initialize(app)
    @app = app
  end

  def call(env)
    status, headers, body = @app.call(env)
    path = env["PATH_INFO"].to_s
    if path.start_with?("/auth/google_oauth2") && status.to_i.between?(300, 399)
      location = headers["Location"] || headers["location"]
      redirect_uri = extract_redirect_uri(location)
      client_id = extract_param(location, "client_id").to_s
      write_log(
        location: "oauth_debug.rb:request_phase",
        message: "OmniAuth request phase redirect",
        data: {
          path: path,
          status: status,
          request_http_host: env["HTTP_HOST"],
          request_server_name: env["SERVER_NAME"],
          request_server_port: env["SERVER_PORT"],
          request_scheme: env["rack.url_scheme"],
          x_forwarded_host: env["HTTP_X_FORWARDED_HOST"],
          redirect_uri_sent_to_google: redirect_uri,
          google_host: (URI.parse(location.to_s).host rescue nil),
          client_id_suffix: client_id[-32..] || client_id,
          pinned_constant_defined: defined?(OAUTH_REDIRECT_URI) ? true : false,
          pinned_constant_value: (defined?(OAUTH_REDIRECT_URI) ? OAUTH_REDIRECT_URI : nil)
        }
      )
    end
    [ status, headers, body ]
  rescue => e
    write_log(location: "oauth_debug.rb:rescue", message: "logger error", data: { error: e.message })
    [ status, headers, body ]
  end

  private

  def extract_redirect_uri(location)
    extract_param(location, "redirect_uri")
  end

  def extract_param(location, key)
    return nil if location.blank?
    query = URI.parse(location).query
    return nil if query.blank?
    URI.decode_www_form(query).to_h[key]
  rescue
    nil
  end

  def write_log(location:, message:, data:)
    entry = {
      sessionId: "e529b7",
      runId: ENV.fetch("DEBUG_RUN_ID", "run1"),
      hypothesisId: "A-B-C-D-E",
      location: location,
      message: message,
      data: data,
      timestamp: (Time.now.to_f * 1000).to_i
    }
    File.open(LOG_PATH, "a") { |f| f.puts(entry.to_json) }
  rescue
    nil
  end
end

Rails.application.config.middleware.insert_before(0, OauthRedirectDebugLogger)
# #endregion
