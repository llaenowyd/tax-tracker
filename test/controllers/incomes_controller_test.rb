require "test_helper"

class IncomesControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get incomes_url
    assert_response :success
  end

  test "should get index as csv" do
    get incomes_url(format: :csv)
    assert_response :success
    assert_equal "text/csv", @response.media_type
    assert_match "Date,Source,Type,Gross Amount,Federal Withholding,State Withholding,Event ID", @response.body
  end

  test "should get new" do
    get new_income_url
    assert_response :success
  end

  test "should create income event" do
    assert_difference -> { Rails.configuration.event_store.read.of_type(IncomeReceived).count }, 1 do
      post incomes_url, params: {
        date: Date.today.to_s,
        source: "Acme Corp",
        type: "W2",
        gross_amount: 5000.0,
        federal_withholding: 1000.0,
        state_withholding: 500.0
      }
    end

    assert_redirected_to incomes_url
    assert_equal "Income successfully recorded!", flash[:notice]
  end

  test "should not create invalid income event" do
    assert_no_difference -> { Rails.configuration.event_store.read.of_type(IncomeReceived).count } do
      post incomes_url, params: {
        date: Date.today.to_s,
        source: "Acme Corp",
        type: "InvalidType",
        gross_amount: 5000.0,
        federal_withholding: 1000.0,
        state_withholding: 500.0
      }
    end

    assert_response :unprocessable_entity
    assert_match /Invalid type: InvalidType/, flash[:alert]
  end
end
