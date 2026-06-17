class IncomeReceived < RailsEventStore::Event
  INCOME_TYPES = [
    "W2",
    "1099",
    "Ordinary Dividend",
    "Qualified Dividend",
    "IRA Distribution",
    "Capital Gain",
    "Interest"
  ].freeze

  def initialize(event_id: SecureRandom.uuid, metadata: nil, data: {})
    validate!(data)
    super
  end

  def date
    data.fetch(:date)
  end

  def source
    data.fetch(:source)
  end

  def type
    data.fetch(:type)
  end

  def gross_amount
    data.fetch(:gross_amount)
  end

  def federal_withholding
    data.fetch(:federal_withholding)
  end

  def state_withholding
    data.fetch(:state_withholding)
  end

  private

  def validate!(data)
    required_keys = [:date, :source, :type, :gross_amount, :federal_withholding, :state_withholding]
    missing = required_keys - data.keys
    raise ArgumentError, "Missing required data keys: #{missing.join(', ')}" if missing.any?

    unless INCOME_TYPES.include?(data[:type])
      raise ArgumentError, "Invalid type: #{data[:type]}. Must be one of: #{INCOME_TYPES.join(', ')}"
    end
  end
end
