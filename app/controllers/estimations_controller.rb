class EstimationsController < ApplicationController
  def show
    events = Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).to_a
    
    @filing_status = params[:filing_status] == "joint" ? "joint" : "single"
    @ira_penalty = params[:ira_penalty] == "1"
    @state_ira_exclusion = params[:state_ira_exclusion] == "1"

    @calculator = EstimationCalculator2026.new(
      events: events,
      filing_status: @filing_status,
      ira_penalty: @ira_penalty,
      state_ira_exclusion: @state_ira_exclusion
    )

    @quarter_metrics = @calculator.calculate_quarters
    @ytd_metrics = @calculator.calculate_ytd
  end
end
