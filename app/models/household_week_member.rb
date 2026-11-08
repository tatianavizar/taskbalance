class HouseholdWeekMember < ApplicationRecord
  belongs_to :household_week
  belongs_to :household_member, optional: true

  # Counted for empty-week streaks: the member was active, not new, and logged nothing.
  def paused_effective?
    paused || amended_paused
  end

  def empty?
    logs_count.zero? && !paused_effective?
  end
end
