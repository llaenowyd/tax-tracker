class TaxDashboard
  # Quarter month ranges (1-indexed month numbers)
  # Q1: Jan-Mar (1..3)
  # Q2: Apr-Jun (4..6)
  # Q3: Jul-Sep (7..9)
  # Q4: Oct-Dec (10..12)
  QUARTER_MONTHS = {
    "Q1" => 1..3,
    "Q2" => 4..5,
    "Q3" => 6..8,
    "Q4" => 9..12
  }.freeze

  attr_reader :year, :events

  def initialize(year: Date.today.year, events: [])
    @year = year
    # Filter events to the given year
    @events = events.select { |e| e.data[:date].year == year }
  end

  # Calculates metrics for YTD and each quarter
  # Returns a Hash structure:
  # {
  #   "YTD" => { total_income: Float, total_federal_tax: Float, total_state_tax: Float, income_by_type: Hash },
  #   "Q1"  => { ... },
  #   ...
  # }
  def calculate
    result = {
      "YTD" => calculate_period_metrics(events)
    }

    QUARTER_MONTHS.each do |quarter_name, month_range|
      quarter_events = events.select { |e| month_range.cover?(e.data[:date].month) }
      result[quarter_name] = calculate_period_metrics(quarter_events)
    end

    result
  end

  private

  def calculate_period_metrics(period_events)
    income_by_type = {}
    IncomeReceived::INCOME_TYPES.each { |type| income_by_type[type] = 0.0 }

    total_gross = 0.0
    total_federal = 0.0
    total_state = 0.0

    period_events.each do |event|
      type = event.data[:type]
      gross = event.data[:gross_amount] || 0.0
      federal = event.data[:federal_withholding] || 0.0
      state = event.data[:state_withholding] || 0.0

      income_by_type[type] += gross if income_by_type.key?(type)
      total_gross += gross
      total_federal += federal
      total_state += state
    end

    {
      total_income: total_gross,
      total_federal_tax: total_federal,
      total_state_tax: total_state,
      income_by_type: income_by_type
    }
  end
end
