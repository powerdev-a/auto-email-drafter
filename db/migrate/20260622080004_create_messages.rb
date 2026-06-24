class CreateMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :messages do |t|
      t.references :user, null: false, foreign_key: true

      t.string :gmail_id, null: false
      t.string :thread_id, null: false
      t.string :rfc822_message_id
      t.string :direction, null: false # "incoming" | "outgoing"

      t.string :from_email
      t.string :from_name
      t.text :to_emails
      t.string :subject
      t.text :snippet
      t.text :body_text
      t.datetime :message_date

      # Triage results (incoming only).
      t.boolean :needs_reply, null: false, default: false
      t.text :summary
      t.boolean :triaged, null: false, default: false

      t.timestamps
    end

    add_index :messages, [ :user_id, :gmail_id ], unique: true
    add_index :messages, [ :user_id, :thread_id ]
    add_index :messages, [ :user_id, :direction ]
    add_index :messages, [ :user_id, :needs_reply ]
  end
end
