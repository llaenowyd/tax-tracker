require "test_helper"

class BackupsControllerTest < ActionDispatch::IntegrationTest
  test "should get show as json" do
    # Ensure entities are registered
    assert_includes EntityRegistry.instance_variable_get(:@entities).map(&:class), IncomeSourceEntity
    assert_includes EntityRegistry.instance_variable_get(:@entities).map(&:class), IncomeReceivedEntity

    get backup_url(format: :json)
    assert_response :success
    assert_equal "application/json", @response.media_type
    
    json = JSON.parse(@response.body)
    assert json.key?("data")
    assert json["data"].key?("income_events")
    assert json["data"].key?("income_sources")
  end

  test "should import data from json and truncate existing" do
    # Seed old records
    Rails.configuration.event_store.publish(
      W2IncomeReceived.new(data: { date: Date.today, source: "Old Source", gross_amount: 100.0, federal_withholding: 0.0, state_withholding: 0.0 }),
      stream_name: "Incomes$all"
    )
    IncomeSource.create!(name: "Old Source", periodicity: "monthly")
    
    assert_equal 1, Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).count
    assert_equal 1, IncomeSource.count

    json_data = {
      data: {
        income_sources: [
          { name: "New Source", periodicity: "biweekly", start_date: "2026-01-01", end_date: "2026-12-31" }
        ],
        income_events: [
          { date: "2026-06-17", source: "New Source", type: "W2", gross_amount: 5000.0, federal_withholding: 1000.0, state_withholding: 500.0 }
        ]
      }
    }

    tempfile = Tempfile.new(["backups", ".json"])
    tempfile.write(JSON.generate(json_data))
    tempfile.rewind

    post backup_url, params: { file: Rack::Test::UploadedFile.new(tempfile.path, "application/json") }

    assert_redirected_to dashboard_url
    assert_equal "Data successfully imported and restored!", flash[:notice]
    
    events = Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).to_a
    assert_equal 1, events.count
    assert_equal "New Source", events.first.source
    
    assert_equal 1, IncomeSource.count
    assert_equal "New Source", IncomeSource.first.name
    assert_equal "biweekly", IncomeSource.first.periodicity
  end

  test "EntityRegistry enforces entity type constraints" do
    assert_raises(ArgumentError) do
      EntityRegistry.register(Object.new)
    end
  end
end
