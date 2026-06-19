require "test_helper"

class TaxDashboardTest < ActiveSupport::TestCase
  def setup
    @events = [
      # Q1 2026
      W2IncomeReceived.new(data: { date: Date.new(2026, 1, 15), source: "W2 Source", gross_amount: 1000.0, federal_withholding: 100.0, state_withholding: 50.0 }),
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 3, 20), source: "1099 Source", gross_amount: 2000.0 }),
      
      # Q2 2026
      OrdinaryDividendReceived.new(data: { date: Date.new(2026, 4, 10), source: "Div Source", gross_amount: 500.0 }),
      QualifiedDividendReceived.new(data: { date: Date.new(2026, 6, 30), source: "Div Source 2", gross_amount: 600.0 }),
      
      # Q3 2026
      InterestReceived.new(data: { date: Date.new(2026, 7, 15), source: "Interest Source", gross_amount: 100.0 }),
      
      # Q4 2026
      IraDistributionReceived.new(data: { date: Date.new(2026, 10, 5), source: "IRA Source", gross_amount: 1200.0, federal_withholding: 120.0, state_withholding: 60.0 }),
      CapitalGainReceived.new(data: { date: Date.new(2026, 12, 25), source: "Gain Source", gross_amount: 800.0 }),
      
      # Other year event (2025)
      W2IncomeReceived.new(data: { date: Date.new(2025, 12, 31), source: "2025 Source", gross_amount: 9999.0, federal_withholding: 999.0, state_withholding: 499.0 })
    ]
  end

  test "calculates metrics correctly for YTD and all quarters" do
    dashboard = TaxDashboard.new(year: 2026, events: @events)
    metrics = dashboard.calculate

    assert_equal 6200.0, metrics["YTD"][:total_income]
    assert_equal 220.0, metrics["YTD"][:total_federal_tax]
    assert_equal 110.0, metrics["YTD"][:total_state_tax]
    
    assert_equal 1000.0, metrics["YTD"][:income_by_type]["W2"]
    assert_equal 2000.0, metrics["YTD"][:income_by_type]["1099"]
    assert_equal 500.0, metrics["YTD"][:income_by_type]["Ordinary Dividend"]
    assert_equal 600.0, metrics["YTD"][:income_by_type]["Qualified Dividend"]
    assert_equal 100.0, metrics["YTD"][:income_by_type]["Interest"]
    assert_equal 1200.0, metrics["YTD"][:income_by_type]["IRA Distribution"]
    assert_equal 800.0, metrics["YTD"][:income_by_type]["Capital Gain"]

    # Q1: W2 (1000) + 1099 (2000) = 3000 gross. Fed: 100. State: 50.
    assert_equal 3000.0, metrics["Q1"][:total_income]
    assert_equal 100.0, metrics["Q1"][:total_federal_tax]
    assert_equal 50.0, metrics["Q1"][:total_state_tax]
    assert_equal 1000.0, metrics["Q1"][:income_by_type]["W2"]
    assert_equal 2000.0, metrics["Q1"][:income_by_type]["1099"]

    # Q2: Ordinary Dividend (500) = 500 gross. Fed: 0. State: 0.
    assert_equal 500.0, metrics["Q2"][:total_income]
    assert_equal 0.0, metrics["Q2"][:total_federal_tax]
    assert_equal 0.0, metrics["Q2"][:total_state_tax]
    assert_equal 500.0, metrics["Q2"][:income_by_type]["Ordinary Dividend"]
    assert_equal 0.0, metrics["Q2"][:income_by_type]["Qualified Dividend"]

    # Q3: Qualified Dividend (600) + Interest (100) = 700 gross. Fed: 0. State: 0.
    assert_equal 700.0, metrics["Q3"][:total_income]
    assert_equal 0.0, metrics["Q3"][:total_federal_tax]
    assert_equal 0.0, metrics["Q3"][:total_state_tax]
    assert_equal 600.0, metrics["Q3"][:income_by_type]["Qualified Dividend"]
    assert_equal 100.0, metrics["Q3"][:income_by_type]["Interest"]

    # Q4: IRA Distribution (1200) + Capital Gain (800) = 2000 gross. Fed: 120. State: 60.
    assert_equal 2000.0, metrics["Q4"][:total_income]
    assert_equal 120.0, metrics["Q4"][:total_federal_tax]
    assert_equal 60.0, metrics["Q4"][:total_state_tax]
    assert_equal 1200.0, metrics["Q4"][:income_by_type]["IRA Distribution"]
    assert_equal 800.0, metrics["Q4"][:income_by_type]["Capital Gain"]
  end
end
