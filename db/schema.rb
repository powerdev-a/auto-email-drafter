# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_06_22_080009) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "vector"

  create_table "draft_edits", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "draft_id", null: false
    t.float "edit_distance"
    t.text "final_body", null: false
    t.text "generated_body", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["draft_id"], name: "index_draft_edits_on_draft_id"
    t.index ["user_id"], name: "index_draft_edits_on_user_id"
  end

  create_table "drafts", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "error_message"
    t.integer "examples_used", default: 0, null: false
    t.text "final_body"
    t.text "generated_body"
    t.string "gmail_draft_id"
    t.bigint "message_id", null: false
    t.string "model"
    t.datetime "sent_at"
    t.string "status", default: "generating", null: false
    t.string "thread_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.float "voice_match_score"
    t.index ["message_id"], name: "index_drafts_on_message_id"
    t.index ["user_id", "status"], name: "index_drafts_on_user_id_and_status"
    t.index ["user_id", "thread_id"], name: "index_drafts_on_user_id_and_thread_id"
    t.index ["user_id"], name: "index_drafts_on_user_id"
  end

  create_table "email_accounts", force: :cascade do |t|
    t.text "access_token"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "history_id"
    t.datetime "last_synced_at"
    t.string "provider", default: "gmail", null: false
    t.text "refresh_token"
    t.string "sync_status", default: "pending", null: false
    t.datetime "token_expires_at"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.datetime "voice_trained_at"
    t.index ["user_id"], name: "index_email_accounts_on_user_id", unique: true
  end

  create_table "insights", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "drafts_sent", default: 0, null: false
    t.integer "emails_handled", default: 0, null: false
    t.date "period_start", null: false
    t.integer "time_saved_minutes", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id", "period_start"], name: "index_insights_on_user_id_and_period_start", unique: true
    t.index ["user_id"], name: "index_insights_on_user_id"
  end

  create_table "messages", force: :cascade do |t|
    t.text "body_text"
    t.datetime "created_at", null: false
    t.string "direction", null: false
    t.string "from_email"
    t.string "from_name"
    t.string "gmail_id", null: false
    t.datetime "message_date"
    t.boolean "needs_reply", default: false, null: false
    t.string "rfc822_message_id"
    t.text "snippet"
    t.string "subject"
    t.text "summary"
    t.string "thread_id", null: false
    t.text "to_emails"
    t.boolean "triaged", default: false, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id", "direction"], name: "index_messages_on_user_id_and_direction"
    t.index ["user_id", "gmail_id"], name: "index_messages_on_user_id_and_gmail_id", unique: true
    t.index ["user_id", "needs_reply"], name: "index_messages_on_user_id_and_needs_reply"
    t.index ["user_id", "thread_id"], name: "index_messages_on_user_id_and_thread_id"
    t.index ["user_id"], name: "index_messages_on_user_id"
  end

  create_table "style_profiles", force: :cascade do |t|
    t.integer "avg_word_count"
    t.string "common_greeting"
    t.string "common_signoff"
    t.datetime "created_at", null: false
    t.string "formality"
    t.text "notes"
    t.integer "samples_count", default: 0, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_style_profiles_on_user_id", unique: true
  end

  create_table "style_samples", force: :cascade do |t|
    t.text "body_text", null: false
    t.datetime "created_at", null: false
    t.vector "embedding", limit: 1536
    t.bigint "message_id"
    t.string "recipient_email"
    t.integer "token_estimate"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["message_id"], name: "index_style_samples_on_message_id"
    t.index ["user_id"], name: "index_style_samples_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "avatar_url"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "google_uid", null: false
    t.string "name"
    t.datetime "onboarded_at"
    t.string "timezone", default: "UTC", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["google_uid"], name: "index_users_on_google_uid", unique: true
  end

  add_foreign_key "draft_edits", "drafts"
  add_foreign_key "draft_edits", "users"
  add_foreign_key "drafts", "messages"
  add_foreign_key "drafts", "users"
  add_foreign_key "email_accounts", "users"
  add_foreign_key "insights", "users"
  add_foreign_key "messages", "users"
  add_foreign_key "style_profiles", "users"
  add_foreign_key "style_samples", "messages"
  add_foreign_key "style_samples", "users"
end
