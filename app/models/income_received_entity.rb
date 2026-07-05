class IncomeReceivedEntity < Entity
  def key
    "income_events"
  end

  def export_data
    events = Rails.configuration.event_store.read.of_type(IncomeReceived.all_classes).to_a
    # Sort chronologically by date then timestamp to maintain insertion order
    events.sort_by { |e| [e.date, e.timestamp] }.map do |event|
      {
        "date" => event.date.to_s,
        "source" => event.source,
        "type" => event.type,
        "gross_amount" => event.gross_amount,
        "federal_withholding" => event.federal_withholding,
        "state_withholding" => event.state_withholding
      }
    end
  end

  def import_data(data_array)
    # Truncate existing
    ActiveRecord::Base.connection.execute("DELETE FROM event_store_events_in_streams WHERE stream = 'Incomes$all'")
    class_names = (IncomeReceived.all_classes.map(&:name) + ["IncomeReceived"]).map { |name| "'#{name}'" }.join(", ")
    ActiveRecord::Base.connection.execute("DELETE FROM event_store_events WHERE event_type IN (#{class_names})")

    # Restore
    data_array.each do |row|
      payload = {
        date: Date.parse(row["date"]),
        source: row["source"],
        type: row["type"],
        gross_amount: row["gross_amount"].to_f,
        federal_withholding: row["federal_withholding"].to_f,
        state_withholding: row["state_withholding"].to_f
      }
      event = IncomeReceived.class_for_type(payload[:type]).new(data: payload)
      Rails.configuration.event_store.publish(event, stream_name: "Incomes$all")
    end
  end
end
