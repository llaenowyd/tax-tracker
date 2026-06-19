class IncomeWithWithholdingReceived < IncomeReceived
  def federal_withholding
    data.fetch(:federal_withholding)
  end

  def state_withholding
    data.fetch(:state_withholding)
  end

  def self.allowed_keys
    super + [:federal_withholding, :state_withholding]
  end
end
