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
end
