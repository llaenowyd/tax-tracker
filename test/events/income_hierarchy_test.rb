require "test_helper"

class IncomeHierarchyTest < ActiveSupport::TestCase
  test "IncomeReceived.class_for_type resolves correct classes" do
    assert_equal W2IncomeReceived, IncomeReceived.class_for_type("W2")
    assert_equal InterestReceived, IncomeReceived.class_for_type("Interest")
    assert_equal IraDistributionReceived, IncomeReceived.class_for_type("IRA Distribution")
    assert_equal TenNinetyNineIncomeReceived, IncomeReceived.class_for_type("1099")
    assert_equal OrdinaryDividendReceived, IncomeReceived.class_for_type("Ordinary Dividend")
    assert_equal QualifiedDividendReceived, IncomeReceived.class_for_type("Qualified Dividend")
    assert_equal CapitalGainReceived, IncomeReceived.class_for_type("Capital Gain")

    assert_raises(ArgumentError) { IncomeReceived.class_for_type("InvalidType") }
  end

  test "InterestReceived slices out and ignores withholding attributes" do
    payload = {
      date: Date.today,
      source: "Bank",
      gross_amount: 500.0,
      federal_withholding: 50.0, # should be sliced out
      state_withholding: 25.0    # should be sliced out
    }

    event = InterestReceived.new(data: payload)
    
    assert_equal "Interest", event.type
    assert_equal 500.0, event.gross_amount
    assert_equal 0.0, event.federal_withholding
    assert_equal 0.0, event.state_withholding

    # Verify that the actual data payload in the event store does NOT contain the withholding keys
    refute event.data.key?(:federal_withholding)
    refute event.data.key?(:state_withholding)
  end

  test "W2IncomeReceived preserves withholding attributes" do
    payload = {
      date: Date.today,
      source: "Company",
      gross_amount: 5000.0,
      federal_withholding: 1000.0,
      state_withholding: 500.0
    }

    event = W2IncomeReceived.new(data: payload)
    
    assert_equal "W2", event.type
    assert_equal 5000.0, event.gross_amount
    assert_equal 1000.0, event.federal_withholding
    assert_equal 500.0, event.state_withholding

    assert event.data.key?(:federal_withholding)
    assert event.data.key?(:state_withholding)
  end

  test "validates required attributes and raises ArgumentError" do
    payload = {
      date: Date.today
      # missing source and gross_amount
    }

    assert_raises(ArgumentError) do
      InterestReceived.new(data: payload)
    end
  end
end
