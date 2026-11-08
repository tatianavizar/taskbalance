require "test_helper"

class WeeklyStatsTest < ActiveSupport::TestCase
  setup do
    @monday = Date.new(2026, 10, 5)
    @week_time = paris(2026, 10, 14, 12) # Wednesday of the following week
  end

  def stats(household, monday = @monday)
    WeeklyStats.new(household, Week.containing(monday, household.time_zone))
  end

  test "a 50/50 split of both charges is balanced" do
    h = make_household
    balanced_week!(h, @monday, per_member: 3)
    s = stats(h)

    assert_equal :balanced, s.outcome
    assert_nil s.neutral_reason
    assert_equal 50, s.fair_share
    assert_equal 40..60, s.zone
    assert_equal [ 50, 50 ], s.members.map(&:mental_share)
    assert_equal [ 50, 50 ], s.members.map(&:execution_share)
    assert s.members.all?(&:in_zone)
    assert_equal({ mental: 6, execution: 6, logs: 6, minutes: 60 }, s.totals)
  end

  test "60/40 is the edge of the zone and still balanced, 70/30 is not" do
    h = make_household
    log_many!(h, member(h, 0), @monday + 1, 3)
    log_many!(h, member(h, 1), @monday + 1, 2)
    assert_equal :balanced, stats(h).outcome
    assert_equal [ 60, 40 ], stats(h).members.map(&:mental_share)

    log_many!(h, member(h, 0), @monday + 2, 4) # 7 vs 2 => 78 %
    assert_equal :unbalanced, stats(h).outcome
  end

  test "both charges must be in the zone" do
    h = make_household
    # mental split evenly, execution carried by one person only
    log!(h, member(h, 0), paris(2026, 10, 6, 10), mental: true, execution: true)
    log!(h, member(h, 1), paris(2026, 10, 6, 11), mental: true, execution: false)
    log!(h, member(h, 0), paris(2026, 10, 6, 12), mental: false, execution: true)
    s = stats(h)

    assert_equal :unbalanced, s.outcome
    assert_equal [ true, true ], s.members.map(&:mental_in_zone)
    assert_equal [ false, false ], s.members.map(&:execution_in_zone) # 100 % / 0 %
    assert_equal [ false, false ], s.members.map(&:in_zone)
  end

  test "time is shown but never counted" do
    h = make_household
    log!(h, member(h, 0), paris(2026, 10, 6, 10), mental: true, execution: true, minutes: 300)
    log!(h, member(h, 1), paris(2026, 10, 6, 11), mental: true, execution: true, minutes: 5)

    s = stats(h)
    assert_equal :balanced, s.outcome
    assert_equal [ 300, 5 ], s.members.map(&:minutes)
  end

  test "a log carrying both loads counts once in logs_count and in both counts" do
    h = make_household
    log!(h, member(h, 0), paris(2026, 10, 6, 10), mental: true, execution: true)
    m = stats(h).members.first
    assert_equal [ 1, 1, 1 ], [ m.mental_count, m.execution_count, m.logs_count ]
  end

  test "three members: fair share 33, zone 23..43" do
    h = make_household(%w[Ann Ben Cleo])
    h.household_members.each { |m| log_many!(h, m, @monday + 1, 2) }
    s = stats(h)

    assert_equal 33, s.fair_share
    assert_equal 23..43, s.zone
    assert_equal :balanced, s.outcome

    log_many!(h, member(h, 0), @monday + 2, 4) # 6 of 10 = 60 %
    assert_equal :unbalanced, stats(h).outcome
  end

  test "three members with shares 23, 43 and 34 are balanced, 44 is not" do
    h = make_household(%w[Ann Ben Cleo])
    # 100 mental+execution logs in total: 23 / 43 / 34
    log_many!(h, member(h, 0), @monday + 1, 23, minutes: 1)
    log_many!(h, member(h, 1), @monday + 1, 43, minutes: 1)
    log_many!(h, member(h, 2), @monday + 1, 34, minutes: 1)
    assert_equal :balanced, stats(h).outcome

    log_many!(h, member(h, 1), @monday + 2, 1, minutes: 1) # 44 of 101 => 44 %
    assert_equal :unbalanced, stats(h).outcome
  end

  test "four members: 25 and 15..35" do
    h = make_household(%w[Ann Ben Cleo Dan])
    assert_equal 25, stats(h).fair_share
    assert_equal 15..35, stats(h).zone
  end

  test "no mental log makes the week neutral, then no execution log" do
    h = make_household
    log!(h, member(h, 0), paris(2026, 10, 6, 10), mental: false, execution: true)
    log!(h, member(h, 1), paris(2026, 10, 6, 11), mental: false, execution: true)
    assert_equal [ :neutral, :no_mental ], [ stats(h).outcome, stats(h).neutral_reason ]

    h2 = make_household
    log!(h2, member(h2, 0), paris(2026, 10, 6, 10), mental: true, execution: false)
    assert_equal [ :neutral, :no_execution ], [ stats(h2).outcome, stats(h2).neutral_reason ]
  end

  test "an empty week is neutral" do
    assert_equal [ :neutral, :no_mental ], [ stats(make_household).outcome, stats(make_household).neutral_reason ]
  end

  test "a household of one is neutral with reason solo" do
    h = make_household(%w[Ann])
    log_many!(h, member(h, 0), @monday + 1, 3)
    assert_equal [ :neutral, :solo ], [ stats(h).outcome, stats(h).neutral_reason ]
  end

  test "the week a member arrives is neutral with reason arrival, the next one counts" do
    h = make_household
    newcomer = User.create!(email: "new@test.com", first_name: "Nia", password: "password123")
    h.household_members.create!(user: newcomer).update_columns(created_at: paris(2026, 10, 7, 9)) # Wednesday
    h = Household.find(h.id)
    h.household_members.each { |m| log_many!(h, m, @monday + 1, 2) }

    assert_equal [ :neutral, :arrival ], [ stats(h).outcome, stats(h).neutral_reason ]
    assert_equal [ false, false, true ], stats(h).members.map(&:arrival)

    h.household_members.each { |m| log_many!(h, m, @monday + 8, 2) }
    assert_equal :balanced, stats(h, @monday + 7).outcome
  end

  test "joining exactly at Monday 00:00 is not an arrival, one second later is" do
    h = make_household
    u = User.create!(email: "edge@test.com", first_name: "Edie", password: "password123")
    m = h.household_members.create!(user: u)
    m.update_columns(created_at: paris(2026, 10, 5, 0, 0, 0))
    assert_not stats(Household.find(h.id)).members.last.arrival
    m.update_columns(created_at: paris(2026, 10, 5, 0, 0, 1))
    assert stats(Household.find(h.id)).members.last.arrival
  end

  test "a member who joins after the week is not part of it" do
    h = make_household
    h.household_members.each { |m| log_many!(h, m, @monday + 1, 2) }
    u = User.create!(email: "late@test.com", first_name: "Lou", password: "password123")
    h.household_members.create!(user: u).update_columns(created_at: paris(2026, 10, 12, 9))

    s = stats(Household.find(h.id))
    assert_equal 2, s.members.size
    assert_equal :balanced, s.outcome
  end

  test "a pause covering the whole week makes the member inactive: a pair becomes neutral paused" do
    h = make_household
    MemberPause.create!(household_member: member(h, 1), starts_on: @monday, ends_on: @monday + 6, skip_retroactive_limit: true)
    log_many!(h, member(h, 0), @monday + 1, 3)
    s = stats(Household.find(h.id))

    assert_equal [ :neutral, :paused ], [ s.outcome, s.neutral_reason ]
    assert_equal [ true, false ], s.members.map(&:active)
    assert_equal 100, s.fair_share
    assert_nil s.members.last.mental_share
  end

  test "in a household of three, one paused member leaves two active members at 50 %" do
    h = make_household(%w[Ann Ben Cleo])
    MemberPause.create!(household_member: member(h, 2), starts_on: @monday, ends_on: @monday + 6, skip_retroactive_limit: true)
    h = Household.find(h.id)
    log_many!(h, member(h, 0), @monday + 1, 2)
    log_many!(h, member(h, 1), @monday + 1, 2)

    s = stats(h)
    assert_equal :balanced, s.outcome
    assert_equal 50, s.fair_share
    assert_equal [ 50, 50, nil ], s.members.map(&:mental_share)
  end

  test "a pause covering 4 days makes the member inactive, 3 days does not" do
    h = make_household(%w[Ann Ben Cleo])
    pause = MemberPause.create!(household_member: member(h, 2), starts_on: @monday, ends_on: @monday + 2, skip_retroactive_limit: true)
    assert_not stats(Household.find(h.id)).members.last.paused

    pause.update_columns(ends_on: @monday + 3)
    assert stats(Household.find(h.id)).members.last.paused
  end

  test "the week is read in the household time zone" do
    h = make_household(zone: "America/New_York")
    # Sunday 23:30 in New York is already Monday in Paris: it belongs to the week before
    ny = ActiveSupport::TimeZone["America/New_York"]
    log!(h, member(h, 0), ny.local(2026, 10, 11, 23, 30))
    log!(h, member(h, 0), ny.local(2026, 10, 12, 0, 30))

    assert_equal 1, stats(h, Date.new(2026, 10, 5)).members.first.logs_count
    assert_equal 1, stats(h, Date.new(2026, 10, 12)).members.first.logs_count
  end

  test "logs of another household or outside the week are ignored" do
    h = make_household
    other = make_household
    log!(other, member(other, 0), paris(2026, 10, 6, 10))
    log!(h, member(h, 0), paris(2026, 10, 4, 23, 59, 59)) # Sunday before
    log!(h, member(h, 0), paris(2026, 10, 12, 0, 0, 0))    # Monday after

    assert_equal 0, stats(h).totals[:logs]
  end

  test "to_h exposes the documented fields" do
    h = make_household
    balanced_week!(h, @monday)
    hash = stats(h).to_h

    assert_equal %i[week_start label outcome neutral_reason fair_share zone totals members], hash.keys
    assert_equal WeeklyStats::MEMBER_FIELDS, hash[:members].first.keys
    assert_equal "Semaine 41", hash[:label]
  end

  test "pauses touching the week are listed without their reason" do
    h = make_household
    MemberPause.create!(household_member: member(h, 1), starts_on: @monday + 1, ends_on: @monday + 2, reason: "secret", skip_retroactive_limit: true)
    pauses = stats(Household.find(h.id)).pauses
    assert_equal [ { first_name: "Ben", starts_on: @monday + 1, ends_on: @monday + 2 } ], pauses
  end
end
