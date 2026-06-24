class CreateDrafts < ActiveRecord::Migration[8.1]
  def change
    create_table :drafts do |t|
      t.references :user, null: false, foreign_key: true
      t.references :message, null: false, foreign_key: true # the incoming message being replied to

      t.string :thread_id, null: false
      t.string :gmail_draft_id
      t.text :generated_body
      t.text :final_body
      t.string :status, null: false, default: "generating" # generating | pending | saved | sent | dismissed | failed
      t.string :model
      t.float :voice_match_score
      t.integer :examples_used, null: false, default: 0
      t.text :error_message
      t.datetime :sent_at

      t.timestamps
    end

    add_index :drafts, [ :user_id, :status ]
    add_index :drafts, [ :user_id, :thread_id ]
  end
end
