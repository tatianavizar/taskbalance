class CreateHouseholdWeeks < ActiveRecord::Migration[8.0]
  def change
    create_table :household_weeks do |t|
      t.references :household, null: false, foreign_key: { on_delete: :cascade }
      t.date :week_start, null: false # local Monday
      t.string :status, null: false, default: "provisional" # provisional / final
      t.string :outcome, null: false # balanced / unbalanced / neutral
      t.string :neutral_reason
      t.integer :fair_share
      t.integer :members_count, null: false, default: 0
      t.integer :logs_count, null: false, default: 0
      t.jsonb :totals, null: false, default: {}
      t.jsonb :pauses, null: false, default: []
      t.datetime :computed_at, null: false
      t.datetime :finalized_at
      # Dated amendment (decision D3 pending): a final snapshot is never rewritten.
      t.string :amended_outcome
      t.string :amended_reason
      t.datetime :amended_at
      t.timestamps
    end
    add_index :household_weeks, [ :household_id, :week_start ], unique: true

    create_table :household_week_members do |t|
      t.references :household_week, null: false, foreign_key: { on_delete: :cascade }
      t.references :household_member, foreign_key: { on_delete: :nullify }
      t.bigint :user_id # no foreign key: the snapshot outlives the account (anonymisable, F5)
      t.string :first_name
      t.string :color
      t.string :monogram
      t.boolean :active, null: false, default: true
      t.boolean :paused, null: false, default: false
      t.boolean :arrival, null: false, default: false
      t.integer :mental_count, null: false, default: 0
      t.integer :execution_count, null: false, default: 0
      t.integer :logs_count, null: false, default: 0
      t.integer :minutes, null: false, default: 0
      t.integer :mental_share
      t.integer :execution_share
      t.boolean :mental_in_zone
      t.boolean :execution_in_zone
      t.boolean :in_zone
      t.boolean :amended_paused, null: false, default: false
      t.timestamps
    end
  end
end
