class CreateMemberPauses < ActiveRecord::Migration[8.0]
  def change
    create_table :member_pauses do |t|
      t.references :household_member, null: false, foreign_key: { on_delete: :cascade }
      t.date :starts_on, null: false
      t.date :ends_on
      t.text :reason # private: never shown to the other members
      t.references :declared_by, foreign_key: { to_table: :users, on_delete: :nullify }
      t.timestamps
    end
    add_index :member_pauses, [ :household_member_id, :starts_on ]
  end
end
