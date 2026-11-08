# A period during which a member is away. Paused weeks never count as empty
# weeks for that member, and a paused member is not an active member.
class MemberPause < ApplicationRecord
  RETROACTIVE_DAYS = 14

  belongs_to :household_member
  belongs_to :declared_by, class_name: "User", optional: true

  # Set by the absence question: the weeks of the question stay eligible past
  # the 14 day limit.
  attr_accessor :skip_retroactive_limit

  validates :starts_on, presence: true
  validate :ends_after_start
  validate :no_overlap
  validate :retroactive_rules, on: :create

  scope :covering, ->(date) { where("starts_on <= ? AND (ends_on IS NULL OR ends_on >= ?)", date, date) }

  def household = household_member.household

  def last_day
    ends_on || Date::Infinity.new
  end

  def overlaps?(date_range)
    starts_on <= date_range.end && (ends_on.nil? || ends_on >= date_range.begin)
  end

  # Number of days of date_range covered by this pause.
  def days_in(date_range)
    from = [ starts_on, date_range.begin ].max
    to = ends_on ? [ ends_on, date_range.end ].min : date_range.end
    [ (to - from).to_i + 1, 0 ].max
  end

  private

  def ends_after_start
    errors.add(:ends_on, :before_start) if starts_on && ends_on && ends_on < starts_on
  end

  def no_overlap
    return unless household_member && starts_on

    others = household_member.member_pauses.where.not(id: id)
    clash = others.any? { |p| p.overlaps?(starts_on..(ends_on || Date.new(9999, 1, 1))) }
    errors.add(:base, :overlap) if clash
  end

  # Retroactive pauses only cover weeks in which the member logged nothing, and
  # start at most 14 days back (except the weeks of an absence question).
  def retroactive_rules
    return unless household_member && starts_on

    zone = household.zone
    today = Time.current.in_time_zone(zone).to_date
    return unless starts_on < today

    unless skip_retroactive_limit
      errors.add(:starts_on, :too_old) if starts_on < today - RETROACTIVE_DAYS
    end

    last = [ ends_on || today, today ].min
    first_week = Week.containing(starts_on, household.time_zone)
    last_week = Week.containing(last, household.time_zone)
    weeks = []
    w = first_week
    while w <= last_week
      weeks << w
      w = w.next
    end
    if weeks.any? { |wk| household.chore_logs.where(user_id: household_member.user_id, completed_at: wk.range).exists? }
      errors.add(:base, :member_logged)
    end
  end
end
