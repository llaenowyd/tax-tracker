class IncomesController < ApplicationController
  def index
    @events = Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).to_a.sort_by { |event| event.date }
  end

  def new
    @source = params[:source]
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

    event = IncomeReceived.class_for_type(payload[:type]).new(data: payload)
    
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
end
