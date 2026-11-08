# Builders for the engine tests. Households are created in the past with
# explicit join dates so that arrival weeks never get in the way by accident.
module EngineHelpers
  PARIS = ActiveSupport::TimeZone["Europe/Paris"]

  def paris(*args) = PARIS.local(*args)

  # Returns the household; members are in `household.household_members` order.
  def make_household(names = %w[Ann Ben], joined: paris(2026, 8, 31, 12), zone: "Europe/Paris")
    users = names.each_with_index.map do |n, i|
      User.create!(email: "#{n.downcase}#{i}-#{SecureRandom.hex(3)}@test.com", first_name: n, password: "password123", time_zone: zone, confirmed_at: joined)
    end
    household = Household.create_for(users.first, name: "Foyer #{SecureRandom.hex(2)}", time_zone: zone)
    users.drop(1).each { |u| HouseholdMember.create!(household: household, user: u) }
    household.update_columns(created_at: joined)
    household.household_members.each_with_index { |m, i| m.update_columns(created_at: joined + i.minutes) }
    household.household_members.reload
    household.household_weeks.reset
    household.reload
  end

  def member(household, i) = household.household_members.reload.order(:created_at, :id).to_a[i]

  def log!(household, who, at, mental: true, execution: false, minutes: 10)
    user = who.is_a?(HouseholdMember) ? who.user : who
    ChoreLog.create!(household: household, user: user, chore_name: "Tâche", mental_load: mental,
                     execution_load: execution, time_spent: minutes, completed_at: at)
  end

  # `count` logs by `who` on the given local date, each carrying the given loads.
  def log_many!(household, who, date, count, mental: true, execution: true, minutes: 10)
    count.times { |i| log!(household, who, paris(date.year, date.month, date.day, 9 + i % 8, i), mental: mental, execution: execution, minutes: minutes) }
  end

  # A fully balanced week for the given members on the Monday `monday`.
  def balanced_week!(household, monday, per_member: 2)
    household.household_members.reload.each do |m|
      log_many!(household, m, monday + 1, per_member)
    end
  end

  # Logs by only the first member of the week: unbalanced for 2+ members.
  def unbalanced_week!(household, monday)
    log_many!(household, member(household, 0), monday + 1, 3)
    log_many!(household, member(household, 1), monday + 2, 1)
  end
end

class ActiveSupport::TestCase
  include EngineHelpers
end
