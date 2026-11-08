require "test_helper"

class MemberPauseTest < ActiveSupport::TestCase
  setup do
    travel_to paris(2026, 10, 14, 12) # Wednesday of week 42
    @h = make_household
    @ben = member(@h, 1)
  end

  def pause(attrs) = MemberPause.new({ household_member: @ben }.merge(attrs))

  test "a future or current pause is valid, as many as wanted" do
    assert pause(starts_on: Date.new(2026, 10, 14), ends_on: Date.new(2026, 10, 20)).save
    assert pause(starts_on: Date.new(2026, 11, 1)).save # open ended
  end

  test "the end cannot precede the start" do
    assert_not pause(starts_on: Date.new(2026, 10, 20), ends_on: Date.new(2026, 10, 19)).valid?
  end

  test "pauses cannot overlap" do
    pause(starts_on: Date.new(2026, 10, 14), ends_on: Date.new(2026, 10, 20)).save!
    assert_not pause(starts_on: Date.new(2026, 10, 20), ends_on: Date.new(2026, 10, 22)).valid?
    assert pause(starts_on: Date.new(2026, 10, 21), ends_on: Date.new(2026, 10, 22)).valid?
    assert_not pause(starts_on: Date.new(2026, 10, 10)).valid? # open ended, runs into the existing one
  end

  test "an open-ended pause blocks any later one" do
    pause(starts_on: Date.new(2026, 10, 14)).save!
    assert_not pause(starts_on: Date.new(2027, 1, 1), ends_on: Date.new(2027, 1, 5)).valid?
  end

  test "a retroactive pause within 14 days on weeks without logs is accepted" do
    assert pause(starts_on: Date.new(2026, 10, 5), ends_on: Date.new(2026, 10, 11)).valid?
  end

  test "a retroactive pause older than 14 days is refused" do
    p = pause(starts_on: Date.new(2026, 9, 29), ends_on: Date.new(2026, 10, 4))
    assert_not p.valid?
    assert p.errors.of_kind?(:starts_on, :too_old)
  end

  test "the 14 day limit does not apply to the weeks of an absence question" do
    assert pause(starts_on: Date.new(2026, 9, 14), ends_on: Date.new(2026, 9, 27), skip_retroactive_limit: true).valid?
  end

  test "a retroactive pause is refused when the member logged in one of the weeks" do
    log!(@h, @ben, paris(2026, 10, 8, 10))
    p = pause(starts_on: Date.new(2026, 10, 5), ends_on: Date.new(2026, 10, 7))
    assert_not p.valid?
    assert p.errors.of_kind?(:base, :member_logged)
  end

  test "another member's logs do not matter" do
    log!(@h, member(@h, 0), paris(2026, 10, 8, 10))
    assert pause(starts_on: Date.new(2026, 10, 5), ends_on: Date.new(2026, 10, 11)).valid?
  end

  test "a pause starting today is not retroactive even if the member logged today" do
    log!(@h, @ben, paris(2026, 10, 14, 9))
    assert pause(starts_on: Date.new(2026, 10, 14), ends_on: Date.new(2026, 10, 18)).valid?
  end

  test "days_in counts the days of a range covered" do
    p = pause(starts_on: Date.new(2026, 10, 7), ends_on: Date.new(2026, 10, 9))
    assert_equal 3, p.days_in(Date.new(2026, 10, 5)..Date.new(2026, 10, 11))
    assert_equal 0, p.days_in(Date.new(2026, 10, 12)..Date.new(2026, 10, 18))
  end
end
