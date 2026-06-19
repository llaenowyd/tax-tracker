class W2IncomeReceived < IncomeWithWithholdingReceived
  def self.income_type
    "W2"
  end
end
