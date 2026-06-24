Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  # ---- Authentication (Google OAuth) ----
  get  "sign_in", to: "sessions#new"
  post "/auth/:provider/callback", to: "sessions#create"
  get  "/auth/:provider/callback", to: "sessions#create"
  get  "/auth/failure",            to: "sessions#failure"
  delete "sign_out", to: "sessions#destroy"

  # ---- Core app ----
  get "today",    to: "today#show"
  get "threads",  to: "threads#index"
  get "threads/:thread_id", to: "threads#show", as: :thread

  resources :drafts, only: [ :update ] do
    member do
      post :send_now
      post :save_to_gmail
      post :dismiss
      post :regenerate
    end
  end

  get "voice",    to: "voice#show"
  get "insights", to: "insights#show"

  get    "settings", to: "settings#show"
  post   "settings/sync", to: "settings#sync", as: :settings_sync
  delete "settings/disconnect", to: "settings#disconnect", as: :settings_disconnect

  # Development-only: explore the UI with seeded data, no Google account needed.
  if Rails.env.development?
    get "dev/demo", to: "sessions#demo"
  end

  # Signed-out users land on the marketing/sign-in page; signed-in users on Today.
  root to: "today#show"
end
