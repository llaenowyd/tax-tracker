require "test_helper"

class IncomeSourcesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @income_source = IncomeSource.create!(
      name: "Standard Source",
      periodicity: "biweekly",
      start_date: Date.new(2026, 1, 1),
      end_date: Date.new(2026, 12, 31)
    )
    @slash_income_source = IncomeSource.create!(
      name: "Brokerage / AAPL",
      periodicity: "quarterly"
    )
  end

  test "should get index" do
    get income_sources_url
    assert_response :success
    assert_select "td", text: "Standard Source"
    assert_select "td", text: "Brokerage / AAPL"
  end

  test "should get new" do
    get new_income_source_url
    assert_response :success
  end

  test "should create income source" do
    assert_difference "IncomeSource.count", 1 do
      post income_sources_url, params: {
        income_source: {
          name: "New Source",
          periodicity: "monthly",
          start_date: "2026-02-01",
          end_date: "2026-11-30"
        }
      }
    end

    assert_redirected_to income_sources_url
    assert_equal "Income source successfully created!", flash[:notice]
  end

  test "should not create invalid income source" do
    assert_no_difference "IncomeSource.count" do
      post income_sources_url, params: {
        income_source: {
          name: "",
          periodicity: "monthly"
        }
      }
    end

    assert_response :unprocessable_entity
  end

  test "should get edit" do
    get edit_income_source_url(@income_source)
    assert_response :success
    # The name should be shown as static text in edit, not as an input
    assert_select "div.static-form-control", text: "Standard Source"
  end

  test "should update income source periodicity and dates but not name" do
    patch income_source_url(@income_source), params: {
      income_source: {
        name: "Renamed Source", # should be ignored
        periodicity: "monthly",
        start_date: "2026-03-01",
        end_date: "2026-10-31"
      }
    }

    assert_redirected_to income_sources_url
    assert_equal "Income source successfully updated!", flash[:notice]

    @income_source.reload
    assert_equal "Standard Source", @income_source.name # Name remained unchanged
    assert_equal "monthly", @income_source.periodicity
    assert_equal Date.new(2026, 3, 1), @income_source.start_date
    assert_equal Date.new(2026, 10, 31), @income_source.end_date
  end

  test "should delete income source" do
    assert_difference "IncomeSource.count", -1 do
      delete income_source_url(@income_source)
    end

    assert_redirected_to income_sources_url
    assert_equal "Income source successfully deleted!", flash[:notice]
  end

  test "should get edit for slash income source" do
    get edit_income_source_url(@slash_income_source)
    assert_response :success
    assert_select "div.static-form-control", text: "Brokerage / AAPL"
  end

  test "should update slash income source" do
    patch income_source_url(@slash_income_source), params: {
      income_source: {
        periodicity: "annual"
      }
    }
    assert_redirected_to income_sources_url
    @slash_income_source.reload
    assert_equal "annual", @slash_income_source.periodicity
  end

  test "should delete slash income source" do
    assert_difference "IncomeSource.count", -1 do
      delete income_source_url(@slash_income_source)
    end
    assert_redirected_to income_sources_url
  end

  test "should show income source details and estimation" do
    event = TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 6, 1), source: "Standard Source", gross_amount: 5000.0 })
    Rails.configuration.event_store.publish(event, stream_name: "Incomes$all")

    get income_source_url(@income_source)
    assert_response :success
    assert_select "h1", text: "Standard Source"
    # biweekly source Standard Source (Jan 1 - Dec 31, 2026) active full year (365 days).
    # expected_occurrences = 26.
    # 1 event of $5,000 received => average $5,000.
    # Projected future = 25.
    # Estimated: 5000 + 25 * 5000 = $130,000.
    assert_select ".card-value", text: "$130,000.00"
    assert_select "td", text: "$5,000.00"
  end
end
