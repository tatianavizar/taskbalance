class ConfirmExistingUsers < ActiveRecord::Migration[8.0]
  # Decision of 2026-11-08: accounts created before confirmable existed are
  # considered confirmed (standard practice). Runs once, so accounts created
  # afterwards are untouched.
  def up
    execute "UPDATE users SET confirmed_at = created_at WHERE confirmed_at IS NULL"
  end

  def down; end
end
