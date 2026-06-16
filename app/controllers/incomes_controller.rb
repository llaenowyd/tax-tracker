class IncomesController < ApplicationController
  def index
    # Fetch all IncomeReceived events to display a basic list
    @events = Rails.configuration.event_store.read.of_type(IncomeReceived).to_a

    respond_to do |format|
      format.html
      format.csv { send_data generate_csv(@events), filename: "incomes-#{Date.today}.csv" }
    end
  end

  def new
    # Just render the form
  end

  def create
    # Construct the payload
    # Note: forms submit strings, so we need to convert amounts to numbers and parse the date.
    payload = {
      date: Date.parse(params[:date]),
      source: params[:source],
      type: params[:type],
      gross_amount: params[:gross_amount].to_f,
      federal_withholding: params[:federal_withholding].to_f,
      state_withholding: params[:state_withholding].to_f
    }

    event = IncomeReceived.new(data: payload)
    
    # Publish the event
    Rails.configuration.event_store.publish(event, stream_name: "Incomes$all")

    redirect_to incomes_path, notice: "Income successfully recorded!"
  rescue ArgumentError => e
    flash.now[:alert] = "Error recording income: #{e.message}"
    render :new, status: :unprocessable_entity
  rescue TypeError, Date::Error => e
    flash.now[:alert] = "Invalid format: #{e.message}"
    render :new, status: :unprocessable_entity
  end

  private

  def generate_csv(events)
    require 'csv'
    CSV.generate(headers: true) do |csv|
      csv << ["Date", "Source", "Type", "Gross Amount", "Federal Withholding", "State Withholding", "Event ID"]
      events.reverse_each do |event|
        csv << [
          event.data[:date],
          event.data[:source],
          event.data[:type],
          event.data[:gross_amount],
          event.data[:federal_withholding],
          event.data[:state_withholding],
          event.event_id
        ]
      end
    end
  end
end
