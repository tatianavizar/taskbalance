# Live figures for one week of a household (see docs/weekly-stats.md).
# Nothing is written. Past weeks are read from HouseholdWeek, which stores the
# result of this class when the week is closed.
class WeeklyStats
  ZONE_MARGIN = 10
  # A pause makes a member inactive for a week when it covers this many days.
  PAUSE_MIN_DAYS = 4

  MEMBER_FIELDS = %i[
    member_id user_id first_name color monogram active paused arrival
    mental_count execution_count logs_count minutes
    mental_share execution_share mental_in_zone execution_in_zone in_zone
  ].freeze
  MemberStats = Struct.new(*MEMBER_FIELDS, keyword_init: true)

  # Pure evaluation shared by the live computation and by amendments of closed
  # weeks (which re-evaluate stored counts, never the logs).
  # rows: hashes with member_id, paused, arrival, mental_count, execution_count,
  # logs_count, minutes (+ identity fields, passed through).
  Result = Struct.new(:outcome, :neutral_reason, :fair_share, :zone, :totals, :members, keyword_init: true)

  def self.evaluate(rows)
    rows = rows.map { |r| r.to_h.symbolize_keys }
    active = rows.reject { |r| r[:paused] }
    fair = active.any? ? (100.0 / active.size).round : nil
    zone = fair && ((fair - ZONE_MARGIN)..(fair + ZONE_MARGIN))
    totals = {
      mental: active.sum { |r| r[:mental_count].to_i },
      execution: active.sum { |r| r[:execution_count].to_i },
      logs: active.sum { |r| r[:logs_count].to_i },
      minutes: active.sum { |r| r[:minutes].to_i }
    }

    members = rows.map do |r|
      is_active = !r[:paused]
      share = ->(count, total) { is_active && total.positive? ? (count.to_i * 100.0 / total).round : nil }
      m_share = share.(r[:mental_count], totals[:mental])
      e_share = share.(r[:execution_count], totals[:execution])
      m_in = m_share && zone.cover?(m_share)
      e_in = e_share && zone.cover?(e_share)
      MemberStats.new(
        member_id: r[:member_id], user_id: r[:user_id], first_name: r[:first_name],
        color: r[:color], monogram: r[:monogram], active: is_active,
        paused: !is_active, arrival: !!r[:arrival],
        mental_count: r[:mental_count].to_i, execution_count: r[:execution_count].to_i,
        logs_count: r[:logs_count].to_i, minutes: r[:minutes].to_i,
        mental_share: m_share, execution_share: e_share,
        mental_in_zone: m_in, execution_in_zone: e_in,
        in_zone: (m_in.nil? || e_in.nil?) ? nil : (m_in && e_in)
      )
    end

    reason =
      if rows.size < 2 then :solo
      elsif rows.any? { |r| r[:arrival] } then :arrival
      elsif active.size < 2 then :paused
      elsif totals[:mental].zero? then :no_mental
      elsif totals[:execution].zero? then :no_execution
      end

    outcome =
      if reason then :neutral
      elsif members.select(&:active).all?(&:in_zone) then :balanced
      else :unbalanced
      end

    Result.new(outcome: outcome, neutral_reason: reason, fair_share: fair, zone: zone, totals: totals, members: members)
  end

  attr_reader :household, :week

  def initialize(household, week = household.current_week)
    @household = household
    @week = week
  end

  def outcome = result.outcome
  def neutral_reason = result.neutral_reason
  def fair_share = result.fair_share
  def zone = result.zone
  def totals = result.totals
  def members = result.members
  def active_members = members.select(&:active)
  def paused_members = members.select(&:paused)

  def to_h
    {
      week_start: week.monday, label: week.label, outcome: outcome, neutral_reason: neutral_reason,
      fair_share: fair_share, zone: zone, totals: totals, members: members.map(&:to_h)
    }
  end

  # Pauses that touch the week, for the report (the reason stays private).
  def pauses
    present_members.flat_map do |m|
      m.member_pauses.select { |p| p.overlaps?(week.date_range) }.map do |p|
        { first_name: m.user.first_name, starts_on: p.starts_on, ends_on: p.ends_on }
      end
    end
  end

  private

  def result
    @result ||= self.class.evaluate(rows)
  end

  # Members who belong to the household by the end of the week.
  def present_members
    @present_members ||= household.household_members
      .includes(:user, :member_pauses).order(:created_at, :id)
      .select { |m| m.created_at <= week.end_at }
  end

  def rows
    logs = household.chore_logs.where(completed_at: week.range, user_id: present_members.map(&:user_id))
                    .group(:user_id)
                    .pluck(:user_id,
                           Arel.sql("COUNT(*)"),
                           Arel.sql("COUNT(*) FILTER (WHERE mental_load)"),
                           Arel.sql("COUNT(*) FILTER (WHERE execution_load)"),
                           Arel.sql("COALESCE(SUM(time_spent), 0)"))
                    .index_by(&:first)

    present_members.map do |m|
      _, total, mental, execution, minutes = logs[m.user_id]
      {
        member_id: m.id, user_id: m.user_id, first_name: m.user.first_name,
        color: m.color, monogram: m.monogram,
        paused: m.paused_during?(week),
        arrival: m.created_at > week.start_at,
        mental_count: mental.to_i, execution_count: execution.to_i,
        logs_count: total.to_i, minutes: minutes.to_i
      }
    end
  end
end
