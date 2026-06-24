class CreateDraftEdits < ActiveRecord::Migration[8.1]
  def change
    create_table :draft_edits do |t|
      t.references :user, null: false, foreign_key: true
      t.references :draft, null: false, foreign_key: true

      t.text :generated_body, null: false
      t.text :final_body, null: false
      t.float :edit_distance # 0.0 (untouched) .. 1.0 (rewritten)

      t.timestamps
    end
  end
end
