class CreateStyleProfiles < ActiveRecord::Migration[8.1]
  def change
    create_table :style_profiles do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }

      t.integer :avg_word_count
      t.string :common_greeting
      t.string :common_signoff
      t.string :formality # "casual" | "neutral" | "formal"
      t.text :notes # free-form learned style notes used in the prompt
      t.integer :samples_count, null: false, default: 0

      t.timestamps
    end
  end
end
