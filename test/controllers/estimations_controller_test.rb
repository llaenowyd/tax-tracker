require "test_helper"

class EstimationsControllerTest < ActionDispatch::IntegrationTest
  test "should get show (estimation page)" do
    get estimation_url
    assert_response :success
    assert_match "2026 Tax Estimation", @response.body
    assert_match "Federal Estimated Taxes (1040-ES)", @response.body
    assert_match "Arkansas State Estimated Taxes (AR1000ES)", @response.body
  end

  test "should accept params and recalculate successfully" do
    get estimation_url, params: { filing_status: "joint", ira_penalty: "1", state_ira_exclusion: "1" }
    assert_response :success
    assert_match "Married Filing Jointly", @response.body
  end
end
