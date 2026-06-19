class DashboardController < ApplicationController
  def show
    events = Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).to_a
    @year = Date.today.year
    @dashboard = TaxDashboard.new(year: @year, events: events)
    @metrics = @dashboard.calculate
  end
end
