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
    assert_match "Date,Source,Type,Gross Amount,Federal Withholding,State Withholding", @response.body
  end

  test "should get new" do
    get new_income_url
    assert_response :success
  end

  test "should create income event" do
    assert_difference -> { Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).count }, 1 do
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
    assert_no_difference -> { Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).count } do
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
    assert_match /Unknown income type: InvalidType/, flash[:alert]
  end

  test "should import incomes from csv and truncate existing" do
    Rails.configuration.event_store.publish(
      W2IncomeReceived.new(data: { date: Date.today, source: "Old Source", gross_amount: 100.0, federal_withholding: 0.0, state_withholding: 0.0 }),
      stream_name: "Incomes$all"
    )
    assert_equal 1, Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).count

    csv_data = <<~CSV
      Date,Source,Type,Gross Amount,Federal Withholding,State Withholding
      2026-06-17,Acme Corp,W2,5000.0,1000.0,500.0
    CSV

    tempfile = Tempfile.new(["incomes", ".csv"])
    tempfile.write(csv_data)
    tempfile.rewind

    post import_incomes_url, params: { file: Rack::Test::UploadedFile.new(tempfile.path, "text/csv") }

    assert_redirected_to incomes_url
    assert_equal "Income events successfully imported and restored!", flash[:notice]
    assert_equal 1, Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).count
    assert_equal "Acme Corp", Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).to_a.last.source
  end
end
