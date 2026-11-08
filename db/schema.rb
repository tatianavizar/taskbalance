# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_11_09_100100) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "chore_logs", force: :cascade do |t|
    t.bigint "chore_id"
    t.bigint "household_id"
    t.bigint "user_id", null: false
    t.boolean "mental_load", null: false
    t.boolean "execution_load", null: false
    t.integer "time_spent", null: false
    t.datetime "completed_at", null: false
    t.string "chore_name"
    t.string "category"
    t.index ["chore_id"], name: "index_chore_logs_on_chore_id"
    t.index ["household_id", "completed_at"], name: "index_chore_logs_on_household_id_and_completed_at"
    t.index ["user_id", "completed_at"], name: "index_chore_logs_on_user_id_and_completed_at"
    t.index ["user_id"], name: "index_chore_logs_on_user_id"
  end

  create_table "chores", force: :cascade do |t|
    t.bigint "task_id"
    t.bigint "household_id", null: false
    t.bigint "assigned_to_id"
    t.integer "status", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "mental_load", default: false, null: false
    t.boolean "execution_load", default: false, null: false
    t.integer "time_required"
    t.date "due_date"
    t.bigint "recurring_chore_id"
    t.string "custom_name"
    t.string "category"
    t.index ["assigned_to_id"], name: "index_chores_on_assigned_to_id"
    t.index ["household_id"], name: "index_chores_on_household_id"
    t.index ["recurring_chore_id"], name: "index_chores_on_recurring_chore_id"
    t.index ["task_id"], name: "index_chores_on_task_id"
  end

  create_table "household_members", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "household_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "role", default: 0, null: false
    t.string "color"
    t.string "monogram"
    t.boolean "monogram_customized", default: false, null: false
    t.index ["household_id", "color"], name: "index_household_members_on_household_id_and_color", unique: true
    t.index ["household_id"], name: "index_household_members_on_household_id"
    t.index ["user_id"], name: "index_household_members_on_user_id", unique: true
  end

  create_table "household_week_members", force: :cascade do |t|
    t.bigint "household_week_id", null: false
    t.bigint "household_member_id"
    t.bigint "user_id"
    t.string "first_name"
    t.string "color"
    t.string "monogram"
    t.boolean "active", default: true, null: false
    t.boolean "paused", default: false, null: false
    t.boolean "arrival", default: false, null: false
    t.integer "mental_count", default: 0, null: false
    t.integer "execution_count", default: 0, null: false
    t.integer "logs_count", default: 0, null: false
    t.integer "minutes", default: 0, null: false
    t.integer "mental_share"
    t.integer "execution_share"
    t.boolean "mental_in_zone"
    t.boolean "execution_in_zone"
    t.boolean "in_zone"
    t.boolean "amended_paused", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["household_member_id"], name: "index_household_week_members_on_household_member_id"
    t.index ["household_week_id"], name: "index_household_week_members_on_household_week_id"
  end

  create_table "household_weeks", force: :cascade do |t|
    t.bigint "household_id", null: false
    t.date "week_start", null: false
    t.string "status", default: "provisional", null: false
    t.string "outcome", null: false
    t.string "neutral_reason"
    t.integer "fair_share"
    t.integer "members_count", default: 0, null: false
    t.integer "logs_count", default: 0, null: false
    t.jsonb "totals", default: {}, null: false
    t.jsonb "pauses", default: [], null: false
    t.datetime "computed_at", null: false
    t.datetime "finalized_at"
    t.string "amended_outcome"
    t.string "amended_reason"
    t.datetime "amended_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["household_id", "week_start"], name: "index_household_weeks_on_household_id_and_week_start", unique: true
    t.index ["household_id"], name: "index_household_weeks_on_household_id"
  end

  create_table "households", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "time_zone", default: "Europe/Paris", null: false
  end

  create_table "invitations", force: :cascade do |t|
    t.string "email", null: false
    t.bigint "household_id", null: false
    t.string "token", null: false
    t.datetime "created_at", precision: nil, null: false
    t.index ["email", "household_id"], name: "index_invitations_on_email_and_household_id", unique: true
    t.index ["token"], name: "index_invitations_on_token", unique: true
  end

  create_table "liked_tasks", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "task_id", null: false
    t.boolean "liked"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["task_id"], name: "index_liked_tasks_on_task_id"
    t.index ["user_id", "task_id"], name: "index_liked_tasks_on_user_id_and_task_id", unique: true
    t.index ["user_id"], name: "index_liked_tasks_on_user_id"
  end

  create_table "member_pauses", force: :cascade do |t|
    t.bigint "household_member_id", null: false
    t.date "starts_on", null: false
    t.date "ends_on"
    t.text "reason"
    t.bigint "declared_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["declared_by_id"], name: "index_member_pauses_on_declared_by_id"
    t.index ["household_member_id", "starts_on"], name: "index_member_pauses_on_household_member_id_and_starts_on"
    t.index ["household_member_id"], name: "index_member_pauses_on_household_member_id"
  end

  create_table "recurring_chores", force: :cascade do |t|
    t.bigint "household_id", null: false
    t.bigint "task_id", null: false
    t.bigint "assigned_to_id"
    t.integer "frequency", null: false
    t.integer "time_required"
    t.boolean "mental_load", default: false, null: false
    t.boolean "execution_load", default: false, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["household_id", "active"], name: "index_recurring_chores_on_household_id_and_active"
    t.index ["household_id"], name: "index_recurring_chores_on_household_id"
    t.index ["task_id"], name: "index_recurring_chores_on_task_id"
  end

  create_table "tasks", force: :cascade do |t|
    t.string "name"
    t.integer "time_required"
    t.integer "priority"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "recurring", default: false, null: false
    t.string "category", default: "other", null: false
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "role", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "time_zone", default: "Europe/Paris", null: false
    t.string "first_name", null: false
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string "unconfirmed_email"
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "chore_logs", "chores", on_delete: :nullify
  add_foreign_key "chore_logs", "households", on_delete: :nullify
  add_foreign_key "chore_logs", "users"
  add_foreign_key "chores", "households"
  add_foreign_key "chores", "recurring_chores"
  add_foreign_key "chores", "tasks", on_delete: :restrict, validate: false
  add_foreign_key "chores", "users", column: "assigned_to_id"
  add_foreign_key "household_members", "households"
  add_foreign_key "household_members", "users"
  add_foreign_key "household_week_members", "household_members", on_delete: :nullify
  add_foreign_key "household_week_members", "household_weeks", on_delete: :cascade
  add_foreign_key "household_weeks", "households", on_delete: :cascade
  add_foreign_key "invitations", "households"
  add_foreign_key "liked_tasks", "tasks"
  add_foreign_key "liked_tasks", "users"
  add_foreign_key "member_pauses", "household_members", on_delete: :cascade
  add_foreign_key "member_pauses", "users", column: "declared_by_id", on_delete: :nullify
  add_foreign_key "recurring_chores", "households"
  add_foreign_key "recurring_chores", "tasks"
  add_foreign_key "recurring_chores", "users", column: "assigned_to_id"
end
