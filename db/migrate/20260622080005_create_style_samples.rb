class CreateStyleSamples < ActiveRecord::Migration[8.1]
  def change
    create_table :style_samples do |t|
      t.references :user, null: false, foreign_key: true
      t.references :message, foreign_key: true

      t.text :body_text, null: false
      t.string :recipient_email
      t.integer :token_estimate
      # text-embedding-3-small produces 1536-dimensional vectors.
      t.vector :embedding, limit: 1536

      t.timestamps
    end
  end
end
