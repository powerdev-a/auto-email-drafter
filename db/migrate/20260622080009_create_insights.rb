class CreateInsights < ActiveRecord::Migration[8.1]
  def change
    create_table :insights do |t|
      t.references :user, null: false, foreign_key: true

      t.date :period_start, null: false
      t.integer :emails_handled, null: false, default: 0
      t.integer :drafts_sent, null: false, default: 0
      t.integer :time_saved_minutes, null: false, default: 0

      t.timestamps
    end

    add_index :insights, [ :user_id, :period_start ], unique: true
  end
end
