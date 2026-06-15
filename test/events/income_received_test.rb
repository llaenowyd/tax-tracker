require "test_helper"

class IncomeReceivedTest < ActiveSupport::TestCase
  test "initializes with valid data" do
    event = IncomeReceived.new(data: {
      date: Date.today,
      source: "Acme Corp",
      type: "W2",
      gross_amount: 5000,
      federal_withholding: 1000,
      state_withholding: 500
    })

    assert_equal "Acme Corp", event.source
    assert_equal "W2", event.type
    assert_equal 5000, event.gross_amount
  end

  test "raises ArgumentError when data is missing" do
    error = assert_raises(ArgumentError) do
      IncomeReceived.new(data: {
        date: Date.today,
        source: "Acme Corp"
      })
    end

    assert_match(/Missing required data keys/, error.message)
  end

  test "raises ArgumentError when type is invalid" do
    error = assert_raises(ArgumentError) do
      IncomeReceived.new(data: {
        date: Date.today,
        source: "Acme Corp",
        type: "InvalidType",
        gross_amount: 5000,
        federal_withholding: 1000,
        state_withholding: 500
      })
    end

    assert_match(/Invalid type: InvalidType/, error.message)
  end
end
