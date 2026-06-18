require "test_helper"

class DashboardControllerTest < ActionDispatch::IntegrationTest
  test "should get root (which points to dashboard#show)" do
    get root_url
    assert_response :success
    assert_match "Tax Dashboard", @response.body
    assert_match "YTD Gross Income", @response.body
  end

  test "should get dashboard show" do
    get dashboard_url
    assert_response :success
    assert_match "Tax Dashboard", @response.body
    assert_match "Quarterly & YTD Breakdown", @response.body
  end
end
