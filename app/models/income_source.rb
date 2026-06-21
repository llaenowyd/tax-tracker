class IncomeSource < ApplicationRecord
  self.primary_key = :name

  PERIODICITIES = %w[biweekly monthly quarterly annual ad_hoc].freeze

  validates :name, presence: true, uniqueness: true
  validates :periodicity, presence: true, inclusion: { in: PERIODICITIES }
  validate :end_date_after_start_date

  def to_param
    Base64.urlsafe_encode64(name, padding: false)
  end

  def estimate_yearly_income(events, year: 2026)
    yearly_estimation(events, year: year)[:estimated_yearly_income]
  end

  def yearly_estimation(events, year: 2026)
    source_events = events.select { |e| e.source == name && e.date.year == year }
    actual_income = source_events.sum(&:gross_amount)
    actual_count = source_events.size

    if actual_count == 0
      return {
        estimated_yearly_income: 0.0,
        actual_income: 0.0,
        actual_count: 0,
        projected_future_occurrences: 0,
        projected_future_income: 0.0,
        expected_occurrences: 0,
        average_amount: 0.0,
        active_days: 0,
        fraction_of_year: 0.0,
        standard_occurrences: 0,
        events_per_period: 0.0
      }
    end

    year_start = Date.new(year, 1, 1)
    year_end = Date.new(year, 12, 31)

    s = start_date ? [start_date, year_start].max : year_start
    e = end_date ? [end_date, year_end].min : year_end

    if s > e
      return {
        estimated_yearly_income: 0.0,
        actual_income: 0.0,
        actual_count: 0,
        projected_future_occurrences: 0,
        projected_future_income: 0.0,
        expected_occurrences: 0,
        average_amount: 0.0,
        active_days: 0,
        fraction_of_year: 0.0,
        standard_occurrences: 0,
        events_per_period: 0.0
      }
    end

    active_days = (e - s + 1).to_i
    fraction_of_year = active_days / 365.0

    standard_occurrences = case periodicity
                           when "biweekly" then 26
                           when "monthly" then 12
                           when "quarterly" then 4
                           when "annual" then 1
                           else 0
                           end

    active_periods_count = source_events.map { |event| period_key(event.date) }.uniq.size
    events_per_period = active_periods_count > 0 ? (actual_count.to_f / active_periods_count) : 1.0

    if standard_occurrences == 0
      expected_occurrences = actual_count
      projected_future_occurrences = 0
    else
      expected_occurrences = (standard_occurrences * fraction_of_year * events_per_period).round
      projected_future_occurrences = [expected_occurrences - actual_count, 0].max
    end

    average_amount = actual_income / actual_count
    projected_future_income = projected_future_occurrences * average_amount
    estimated_yearly_income = actual_income + projected_future_income

    {
      estimated_yearly_income: estimated_yearly_income,
      actual_income: actual_income,
      actual_count: actual_count,
      projected_future_occurrences: projected_future_occurrences,
      projected_future_income: projected_future_income,
      expected_occurrences: expected_occurrences,
      average_amount: average_amount,
      active_days: active_days,
      fraction_of_year: fraction_of_year,
      standard_occurrences: standard_occurrences,
      events_per_period: events_per_period
    }
  end

  private

  def period_key(date)
    case periodicity
    when "monthly"
      [date.year, date.month]
    when "quarterly"
      [date.year, (date.month - 1) / 3]
    when "biweekly"
      ref_date = start_date || Date.new(date.year, 1, 1)
      [date.year, ((date - ref_date).to_i / 14)]
    when "annual"
      date.year
    else
      date.year
    end
  end

  def end_date_after_start_date
    return if start_date.blank? || end_date.blank?

    if end_date < start_date
      errors.add(:end_date, "must be after or equal to the start date")
    end
  end
end
