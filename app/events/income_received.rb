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

  def date
    data.fetch(:date)
  end

  def source
    data.fetch(:source)
  end

  def type
    self.class.income_type
  end

  def gross_amount
    data.fetch(:gross_amount)
  end

  def federal_withholding
    0.0
  end

  def state_withholding
    0.0
  end

  def initialize(event_id: SecureRandom.uuid, metadata: nil, data: {})
    allowed_data = data.slice(*self.class.allowed_keys)
    validate!(allowed_data)
    super(event_id: event_id, metadata: metadata, data: allowed_data)
  end

  def self.allowed_keys
    [:date, :source, :gross_amount]
  end

  def self.all_classes
    [
      W2IncomeReceived,
      TenNinetyNineIncomeReceived,
      OrdinaryDividendReceived,
      QualifiedDividendReceived,
      IraDistributionReceived,
      CapitalGainReceived,
      InterestReceived
    ]
  end

  def self.class_for_type(type)
    all_classes.find { |klass| klass.income_type == type } || raise(ArgumentError, "Unknown income type: #{type}")
  end

  private

  def validate!(data)
    required = self.class.allowed_keys
    missing = required - data.keys
    raise ArgumentError, "Missing required data keys: #{missing.join(', ')}" if missing.any?
  end
end
