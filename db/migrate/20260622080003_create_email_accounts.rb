class CreateEmailAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :email_accounts do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.string :provider, null: false, default: "gmail"
      t.string :email, null: false

      # Encrypted at the application layer via Active Record Encryption.
      t.text :access_token
      t.text :refresh_token
      t.datetime :token_expires_at

      # Gmail incremental sync cursor.
      t.string :history_id
      t.string :sync_status, null: false, default: "pending"
      t.datetime :last_synced_at
      t.datetime :voice_trained_at

      t.timestamps
    end
  end
end
