require "test_helper"

class EstimationCalculator2026Test < ActiveSupport::TestCase
  test "calculates federal ordinary income tax progressive brackets correctly" do
    # For a Single filer with 2026 W2 income of $66,100
    # AGI = 66,100. Taxable = 66,100 - 16,100 (standard deduction) = $50,000.
    # Brackets:
    # - 10% on first 12,400 = 1,240
    # - 12% on next 37,600 (50,000 - 12,400) = 4,512
    # Total ordinary tax = 1,240 + 4,512 = 5,752
    events = [
      W2IncomeReceived.new(data: { date: Date.new(2026, 6, 1), source: "Employer", gross_amount: 66_100.0, federal_withholding: 0.0, state_withholding: 0.0 })
    ]

    calc = EstimationCalculator2026.new(events: events, filing_status: "single")
    ytd = calc.calculate_ytd

    assert_equal 66_100.0, ytd[:annualized_total_income]
    assert_in_delta 5_752.0, ytd[:federal_tax_liability], 0.01
  end

  test "calculates SECA tax for 1099 self-employment income and deduction" do
    # 1099 Gross = $100,000.
    # Net SE = 100,000 * 0.9235 = $92,350.
    # SS tax = 92,350 * 12.4% = 11,451.40.
    # Medicare tax = 92,350 * 2.9% = 2,678.15.
    # Total SECA = 11,451.40 + 2,678.15 = 14,129.55.
    # SECA deduction = 14,129.55 * 0.5 = 7,064.78.
    # AGI = 100,000 - 7,064.78 = 92,935.22.
    events = [
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 6, 1), source: "Client", gross_amount: 100_000.0 })
    ]

    calc = EstimationCalculator2026.new(events: events, filing_status: "single")
    ytd = calc.calculate_ytd

    assert_in_delta 14_129.55, ytd[:federal_breakdown][:seca_tax], 0.01
    assert_in_delta 92_935.22, ytd[:federal_breakdown][:agi], 0.01
  end

  test "caps SECA Social Security portion based on W2 wage limit" do
    # W2 = $170,000. 1099 = $20,000.
    # Net SE = 20,000 * 0.9235 = 18,470.
    # SS wage limit is $176,100.
    # Taxable SS portion of net SE is capped at [18,470, 176,100 - 170,000].min = 6,100.
    # Capped SS tax = 6,100 * 12.4% = 756.40.
    # Medicare tax = 18,470 * 2.9% = 535.63.
    # Total SECA tax = 756.40 + 535.63 = 1,292.03.
    events = [
      W2IncomeReceived.new(data: { date: Date.new(2026, 3, 1), source: "Employer", gross_amount: 170_000.0, federal_withholding: 0.0, state_withholding: 0.0 }),
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 6, 1), source: "Client", gross_amount: 20_000.0 })
    ]

    calc = EstimationCalculator2026.new(events: events, filing_status: "single")
    ytd = calc.calculate_ytd

    assert_in_delta 1_292.03, ytd[:federal_breakdown][:seca_tax], 0.1
  end

  test "stacks qualified dividends and capital gains on ordinary income" do
    # Single. Ordinary gross income = $40,000. Qualified Dividend = $20,000.
    # Total gross = $60,000.
    # Standard deduction = $16,100.
    # Taxable Ordinary = 40,000 - 16,100 = $23,900.
    # Taxable Capital Gains = $20,000.
    # Ordinary Tax: 10% on first $12,400 = 1,240. 12% on remaining $11,500 = 1,380. Total Ordinary = $2,620.
    # Capital Gains Brackets (Stacked on top of $23,900 up to $43,900):
    # - 0% rate limit is $49,450.
    # - Portions of Capital Gains below $49,450 are taxed at 0%.
    #   Specifically, from $23,900 to $49,450 is $25,550.
    #   Since our capital gains ($20,000) fits entirely under the $49,450 limit, the stacked capital gains tax is 0%.
    events = [
      W2IncomeReceived.new(data: { date: Date.new(2026, 5, 1), source: "Employer", gross_amount: 40_000.0, federal_withholding: 0.0, state_withholding: 0.0 }),
      QualifiedDividendReceived.new(data: { date: Date.new(2026, 6, 1), source: "Broker", gross_amount: 20_000.0 })
    ]

    calc = EstimationCalculator2026.new(events: events, filing_status: "single")
    ytd = calc.calculate_ytd

    assert_equal 0.0, ytd[:federal_breakdown][:cap_gains_tax]
    assert_in_delta 2_620.0, ytd[:federal_breakdown][:ordinary_tax], 0.01
  end

  test "applies NIIT on excess investment income" do
    # Single. W2 = $220,000. Interest = $10,000.
    # Total Gross/AGI = $230,000.
    # AGI threshold for Single = $200,000.
    # Excess AGI = 230,000 - 200,000 = $30,000.
    # Net investment income = $10,000 (Interest).
    # Taxable NIIT amount = [10,000, 30,000].min = $10,000.
    # NIIT tax = 10,000 * 3.8% = $380.
    events = [
      W2IncomeReceived.new(data: { date: Date.new(2026, 3, 1), source: "Employer", gross_amount: 220_000.0, federal_withholding: 0.0, state_withholding: 0.0 }),
      InterestReceived.new(data: { date: Date.new(2026, 6, 1), source: "Bank", gross_amount: 10_000.0 })
    ]

    calc = EstimationCalculator2026.new(events: events, filing_status: "single")
    ytd = calc.calculate_ytd

    assert_in_delta 380.0, ytd[:federal_breakdown][:niit_tax], 0.01
  end

  test "applies 10% federal early withdrawal penalty on IRA distribution if checked" do
    events = [
      IraDistributionReceived.new(data: { date: Date.new(2026, 6, 1), source: "Fidelity", gross_amount: 5_000.0, federal_withholding: 0.0, state_withholding: 0.0 })
    ]

    calc_no_pen = EstimationCalculator2026.new(events: events, ira_penalty: false)
    assert_equal 0.0, calc_no_pen.calculate_ytd[:federal_breakdown][:ira_penalty_tax]

    calc_with_pen = EstimationCalculator2026.new(events: events, ira_penalty: true)
    assert_equal 500.0, calc_with_pen.calculate_ytd[:federal_breakdown][:ira_penalty_tax]
  end

  test "calculates Arkansas state tax incorporating exemptions and exclusions" do
    # W2 = $40,000. Capital Gain = $10,000. IRA = $8,000.
    # Arkansas rules:
    # - Qualified/Ordinary dividends taxed as ordinary
    # - 50% Capital Gains exemption: 10,000 * 50% = 5,000 taxable.
    # - State IRA retirement exclusion: 8,000 - 6,000 = 2,000 taxable (if checked).
    # Gross state AGI = 40,000 + 5,000 (taxable cap gain) + 2,000 (taxable IRA) = $47,000.
    # Standard deduction = $2,470.
    # State Taxable = 47,000 - 2,470 = $44,530.
    events = [
      W2IncomeReceived.new(data: { date: Date.new(2026, 3, 1), source: "Employer", gross_amount: 40_000.0, federal_withholding: 0.0, state_withholding: 0.0 }),
      CapitalGainReceived.new(data: { date: Date.new(2026, 6, 1), source: "Broker", gross_amount: 10_000.0 }),
      IraDistributionReceived.new(data: { date: Date.new(2026, 9, 1), source: "Fidelity", gross_amount: 8_000.0, federal_withholding: 0.0, state_withholding: 0.0 })
    ]

    calc = EstimationCalculator2026.new(events: events, filing_status: "single", state_ira_exclusion: true)
    ytd = calc.calculate_ytd

    assert_in_delta 5_000.0, ytd[:state_breakdown][:cap_gains_exemption_applied], 0.01
    assert_in_delta 6_000.0, ytd[:state_breakdown][:ira_exclusion_applied], 0.01
    assert_in_delta 44_530.0, ytd[:state_breakdown][:taxable_income], 0.01
  end

  test "quarterly calculations perform selective extrapolation and incremental liability allocation" do
    # Q1: W2 of $10,000 and Interest of $100. (months 1-3)
    # Expected: W2 is NOT extrapolated (annualized W2 = $10,000). Interest IS extrapolated (annualized Interest = 100 * 4 = $400).
    # Total annualized income for Q1 = $10,400.
    # Q2: Interest of $200 (added in Q2, month 4, making cumulative Interest = $300 up to Q2 end month 5).
    # Expected annualized cumulative Interest at Q2 = 300 * (12 / 5) = $720.
    # Cumulative W2 at Q2 = $10,000 (flat).
    # Total annualized income for Q2 = $10,720.
    
    events = [
      W2IncomeReceived.new(data: { date: Date.new(2026, 1, 15), source: "Employer", gross_amount: 10_000.0, federal_withholding: 0.0, state_withholding: 0.0 }),
      InterestReceived.new(data: { date: Date.new(2026, 2, 20), source: "Bank", gross_amount: 100.0 }),
      InterestReceived.new(data: { date: Date.new(2026, 4, 10), source: "Bank", gross_amount: 200.0 })
    ]

    calc = EstimationCalculator2026.new(events: events, filing_status: "single")
    quarters = calc.calculate_quarters

    assert_equal 10_400.0, quarters["Q1"][:annualized_total_income]
    assert_equal 10_720.0, quarters["Q2"][:annualized_total_income]

    # Check that the actual income for each quarter is correct (not cumulative)
    assert_equal 10_000.0, quarters["Q1"][:actual_income]["W2"]
    assert_equal 100.0, quarters["Q1"][:actual_income]["Interest"]

    assert_equal 0.0, quarters["Q2"][:actual_income]["W2"]
    assert_equal 200.0, quarters["Q2"][:actual_income]["Interest"]
  end

  test "projects W2 income using configured biweekly IncomeSource" do
    IncomeSource.create!(name: "Biweekly Employer", periodicity: "biweekly", start_date: Date.new(2026, 1, 1), end_date: Date.new(2026, 12, 31))
    
    events = [
      W2IncomeReceived.new(data: { date: Date.new(2026, 1, 10), source: "Biweekly Employer", gross_amount: 2500.0, federal_withholding: 0.0, state_withholding: 0.0 }),
      W2IncomeReceived.new(data: { date: Date.new(2026, 1, 24), source: "Biweekly Employer", gross_amount: 2500.0, federal_withholding: 0.0, state_withholding: 0.0 }),
      W2IncomeReceived.new(data: { date: Date.new(2026, 2, 7), source: "Biweekly Employer", gross_amount: 2500.0, federal_withholding: 0.0, state_withholding: 0.0 }),
      W2IncomeReceived.new(data: { date: Date.new(2026, 2, 21), source: "Biweekly Employer", gross_amount: 2500.0, federal_withholding: 0.0, state_withholding: 0.0 }),
      W2IncomeReceived.new(data: { date: Date.new(2026, 3, 7), source: "Biweekly Employer", gross_amount: 2500.0, federal_withholding: 0.0, state_withholding: 0.0 }),
      W2IncomeReceived.new(data: { date: Date.new(2026, 3, 21), source: "Biweekly Employer", gross_amount: 2500.0, federal_withholding: 0.0, state_withholding: 0.0 })
    ]

    calc = EstimationCalculator2026.new(events: events, filing_status: "single")
    quarters = calc.calculate_quarters

    assert_equal 65_000.0, quarters["Q1"][:annualized_total_income]
  end

  test "projects 1099 income using configured monthly IncomeSource" do
    IncomeSource.create!(name: "Monthly Client", periodicity: "monthly", start_date: Date.new(2026, 6, 1), end_date: Date.new(2026, 12, 31))
    
    events = [
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 6, 15), source: "Monthly Client", gross_amount: 5000.0 })
    ]

    calc = EstimationCalculator2026.new(events: events, filing_status: "single")
    quarters = calc.calculate_quarters

    assert_equal 35_000.0, quarters["Q3"][:annualized_total_income]
  end

  test "distributes estimated income proportionally for multi-type configured source" do
    IncomeSource.create!(name: "Fidelity Broker", periodicity: "monthly", start_date: Date.new(2026, 1, 1), end_date: Date.new(2026, 12, 31))
    
    events = [
      OrdinaryDividendReceived.new(data: { date: Date.new(2026, 1, 15), source: "Fidelity Broker", gross_amount: 200.0 }),
      InterestReceived.new(data: { date: Date.new(2026, 2, 15), source: "Fidelity Broker", gross_amount: 100.0 })
    ]

    calc = EstimationCalculator2026.new(events: events, filing_status: "single")
    quarters = calc.calculate_quarters

    assert_equal 1800.0, quarters["Q1"][:annualized_total_income]
  end
end
