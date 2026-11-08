# Snapshot of one week of a household (see docs/weekly-stats.md). A final week
# is never rewritten: a pause declared afterwards adds a dated amendment.
class HouseholdWeek < ApplicationRecord
  belongs_to :household
  has_many :household_week_members, dependent: :destroy

  enum :status, { provisional: "provisional", final: "final" }, default: :provisional

  validates :week_start, presence: true, uniqueness: { scope: :household_id }
  validates :outcome, inclusion: { in: %w[balanced unbalanced neutral] }
  validates :neutral_reason, inclusion: { in: %w[solo arrival paused no_mental no_execution] }, allow_nil: true

  scope :chronological, -> { order(:week_start) }

  def week
    Week.new(week_start, household.zone)
  end

  def amended?
    amended_at.present?
  end

  def effective_outcome
    amended? ? amended_outcome : outcome
  end

  def effective_neutral_reason
    amended? ? amended_reason : neutral_reason
  end

  def balanced? = effective_outcome == "balanced"
  def neutral? = effective_outcome == "neutral"

  # Rows the way WeeklyStats.evaluate expects them, with amendments applied.
  def evaluation_rows
    household_week_members.map do |m|
      m.attributes.symbolize_keys.merge(member_id: m.household_member_id, paused: m.paused || m.amended_paused)
    end
  end
end
