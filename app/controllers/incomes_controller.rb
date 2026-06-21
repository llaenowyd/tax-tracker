class IncomesController < ApplicationController
  def index
    @events = Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).to_a.sort_by { |event| event.date }

    respond_to do |format|
      format.html
      format.csv { send_data generate_csv(@events), filename: "incomes-#{Date.today}.csv" }
    end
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

  def import
    if params[:file].blank?
      redirect_to incomes_path, alert: "Please select a CSV file to import."
      return
    end

    require 'csv'

    ActiveRecord::Base.transaction do
      # Truncate existing income events directly to act as a clean restore.
      ActiveRecord::Base.connection.execute("DELETE FROM event_store_events_in_streams WHERE stream = 'Incomes$all'")
      class_names = (IncomeReceived.all_classes.map(&:name) + ["IncomeReceived"]).map { |name| "'#{name}'" }.join(", ")
      ActiveRecord::Base.connection.execute("DELETE FROM event_store_events WHERE event_type IN (#{class_names})")

      # Parse the CSV file and publish events.
      # The export used reverse_each, so we reverse the rows again to maintain original chronological insertion order.
      csv_table = CSV.read(params[:file].path, headers: true)
      
      csv_table.reverse_each do |row|
        payload = {
          date: Date.parse(row["Date"]),
          source: row["Source"],
          type: row["Type"],
          gross_amount: row["Gross Amount"].to_f,
          federal_withholding: row["Federal Withholding"].to_f,
          state_withholding: row["State Withholding"].to_f
        }
        event = IncomeReceived.class_for_type(payload[:type]).new(data: payload)
        Rails.configuration.event_store.publish(event, stream_name: "Incomes$all")
      end
    end

    redirect_to incomes_path, notice: "Income events successfully imported and restored!"
  rescue => e
    redirect_to incomes_path, alert: "Error importing file: #{e.message}"
  end

  private

  def generate_csv(events)
    require 'csv'
    CSV.generate(headers: true) do |csv|
      csv << ["Date", "Source", "Type", "Gross Amount", "Federal Withholding", "State Withholding"]
      events.reverse_each do |event|
        csv << [
          event.date,
          event.source,
          event.type,
          event.gross_amount,
          event.federal_withholding,
          event.state_withholding
        ]
      end
    end
  end
end
