# Seeds a demo user so the UI can be explored without connecting Gmail.
# Idempotent: safe to run repeatedly.

user = User.find_or_create_by!(google_uid: "demo-uid") do |u|
  u.email = "demo@autodraft.app"
  u.name = "Demo User"
  u.timezone = "America/New_York"
end
user.update!(onboarded_at: Time.current)

account = user.email_account || user.build_email_account
account.update!(
  provider: "gmail",
  email: "demo@autodraft.app",
  access_token: "demo-token",
  refresh_token: "demo-refresh",
  token_expires_at: 1.hour.from_now,
  sync_status: "ready",
  last_synced_at: 10.minutes.ago,
  voice_trained_at: 1.day.ago
)

# ---- Voice profile + sent samples ----
profile = user.style_profile || user.build_style_profile
profile.update!(
  avg_word_count: 62,
  common_greeting: "Hi",
  common_signoff: "Best",
  formality: "neutral",
  samples_count: 5,
  notes: "Writes roughly 62-word replies. Usually opens with “Hi”. Usually signs off with “Best”. Overall tone is neutral."
)

sent_examples = [
  "Hi Dana, thanks for the heads up. Tuesday at 2 works great on my end — I'll send a calendar invite shortly. Best, Demo",
  "Hi Marco, appreciate the proposal. The scope looks right; my only note is to tighten the timeline on phase two. Happy to chat live if easier. Best, Demo",
  "Hey Sam, no worries at all — take the time you need. Let's reconnect next week once things settle. Best, Demo",
  "Hi Priya, quick one: can you share the latest numbers before our sync? Want to come prepared. Thanks, Demo",
  "Hi team, great work shipping this. Let's do a short retro Friday to capture what we learned. Best, Demo"
]
sent_examples.each_with_index do |body, i|
  sample = user.style_samples.find_or_create_by!(body_text: body) do |s|
    s.recipient_email = "contact#{i}@example.com"
    s.token_estimate = body.length / 4
  end
  sample.update!(embedding: Llm.embed(body)) if sample.embedding.blank?
end

# ---- Incoming threads that need a reply + ready drafts ----
incoming = [
  {
    from_name: "Dana Whitfield", from_email: "dana@northwind.co",
    subject: "Re: Q3 planning sync",
    summary: "Dana is asking if you can move the planning sync to Tuesday.",
    body: "Hi Demo,\n\nWould you be able to move our planning sync to Tuesday afternoon? Something came up on Monday. Let me know what works.\n\nThanks,\nDana",
    draft: "Hi Dana,\n\nTuesday afternoon works well for me — let's say 2pm? I'll send over an updated calendar invite shortly.\n\nLooking forward to it.\n\nBest,\nDemo"
  },
  {
    from_name: "Marco Reyes", from_email: "marco@brightlabs.io",
    subject: "Partnership proposal",
    summary: "Marco shared a partnership proposal and wants your thoughts.",
    body: "Hi Demo,\n\nAttaching our partnership proposal. Keen to hear your thoughts, especially on the timeline. Are you free this week to discuss?\n\nBest,\nMarco",
    draft: "Hi Marco,\n\nThanks for sending this over — the overall scope looks right to me. My main note is tightening the phase-two timeline a little. Happy to talk it through live; I'm free Thursday afternoon if that suits.\n\nBest,\nDemo"
  },
  {
    from_name: "Priya Nair", from_email: "priya@datadeck.com",
    subject: "Numbers before our 1:1?",
    summary: "Priya asks for the latest numbers ahead of your 1:1.",
    body: "Hi Demo,\n\nCould you share the latest numbers before our 1:1 tomorrow? Want to make sure we're looking at the same data.\n\nThanks,\nPriya",
    draft: "Hi Priya,\n\nOf course — I'll pull together the latest figures and send them across this afternoon so we're aligned before tomorrow.\n\nThanks,\nDemo"
  }
]

incoming.each_with_index do |item, i|
  message = user.messages.find_or_initialize_by(gmail_id: "demo-incoming-#{i}")
  message.assign_attributes(
    thread_id: "demo-thread-#{i}",
    rfc822_message_id: "<demo-#{i}@example.com>",
    direction: "incoming",
    from_name: item[:from_name],
    from_email: item[:from_email],
    to_emails: "demo@autodraft.app",
    subject: item[:subject],
    snippet: item[:body].truncate(120),
    body_text: item[:body],
    message_date: (i + 1).hours.ago,
    needs_reply: true,
    summary: item[:summary],
    triaged: true
  )
  message.save!

  draft = user.drafts.find_or_initialize_by(message_id: message.id)
  draft.assign_attributes(
    thread_id: message.thread_id,
    generated_body: item[:draft],
    status: "pending",
    model: "Fallback",
    voice_match_score: 0.85 + (i * 0.03),
    examples_used: 4
  )
  draft.save!
end

# ---- A little history for Insights + Voice ----
3.times do |i|
  week = (i + 1).weeks.ago.to_date.beginning_of_week
  insight = user.insights.find_or_create_by!(period_start: week)
  insight.update!(drafts_sent: [ 12, 9, 15 ][i], emails_handled: [ 18, 14, 22 ][i], time_saved_minutes: [ 36, 27, 45 ][i])
end

# A couple of sent drafts with edits to show the "getting sharper" trend.
sent_message = user.messages.find_or_create_by!(gmail_id: "demo-sent-history") do |m|
  m.thread_id = "demo-thread-history"
  m.direction = "incoming"
  m.from_email = "older@example.com"
  m.subject = "Older request"
  m.body_text = "Could you confirm the details?"
  m.message_date = 8.days.ago
  m.needs_reply = true
  m.triaged = true
end
# Reset history each run so re-seeding stays idempotent and the trend is correct.
user.draft_edits.destroy_all
user.drafts.where(message_id: sent_message.id).destroy_all
[ 0.32, 0.12, 0.04 ].each_with_index do |dist, i|
  d = user.drafts.create!(message: sent_message, thread_id: sent_message.thread_id,
    generated_body: "Draft #{i}", final_body: "Final #{i}", status: "sent",
    sent_at: (7 - i * 2).days.ago, model: "Fallback", voice_match_score: 0.8)
  edit = DraftEdit.create!(user: user, draft: d, generated_body: "Draft #{i}", final_body: "Final #{i}")
  # Override the heuristic so the demo shows a clear downward (improving) trend.
  edit.update_column(:edit_distance, dist)
end

puts "Seeded demo user: demo@autodraft.app (visit /dev/demo to sign in)"
