class IraDistributionReceived < IncomeWithWithholdingReceived
  def self.income_type
    "IRA Distribution"
  end
end
