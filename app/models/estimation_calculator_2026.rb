class EstimationCalculator2026
  # Federal ordinary income tax brackets for 2026
  FEDERAL_ORDINARY_SINGLE = [
    { limit: 12_400.0, rate: 0.10 },
    { limit: 50_400.0, rate: 0.12 },
    { limit: 105_700.0, rate: 0.22 },
    { limit: 201_775.0, rate: 0.24 },
    { limit: 256_225.0, rate: 0.32 },
    { limit: 640_600.0, rate: 0.35 },
    { limit: Float::INFINITY, rate: 0.37 }
  ].freeze

  FEDERAL_ORDINARY_JOINT = [
    { limit: 24_800.0, rate: 0.10 },
    { limit: 100_800.0, rate: 0.12 },
    { limit: 211_400.0, rate: 0.22 },
    { limit: 403_550.0, rate: 0.24 },
    { limit: 512_450.0, rate: 0.32 },
    { limit: 768_700.0, rate: 0.35 },
    { limit: Float::INFINITY, rate: 0.37 }
  ].freeze

  # Federal long-term capital gains brackets for 2026
  FEDERAL_CAP_GAINS_SINGLE = [
    { limit: 49_450.0, rate: 0.00 },
    { limit: 545_500.0, rate: 0.15 },
    { limit: Float::INFINITY, rate: 0.20 }
  ].freeze

  FEDERAL_CAP_GAINS_JOINT = [
    { limit: 98_900.0, rate: 0.00 },
    { limit: 613_700.0, rate: 0.15 },
    { limit: Float::INFINITY, rate: 0.20 }
  ].freeze

  # Arkansas state individual income tax brackets for 2026
  ARKANSAS_BRACKETS = [
    { limit: 5_599.0, rate: 0.00 },
    { limit: 11_199.0, rate: 0.02 },
    { limit: 15_999.0, rate: 0.03 },
    { limit: 26_399.0, rate: 0.034 },
    { limit: Float::INFINITY, rate: 0.037 }
  ].freeze

  # 2026 Standard Deduction amounts
  FEDERAL_STANDARD_DEDUCTION_SINGLE = 16_100.0
  FEDERAL_STANDARD_DEDUCTION_JOINT = 32_200.0

  ARKANSAS_STANDARD_DEDUCTION_SINGLE = 2_470.0
  ARKANSAS_STANDARD_DEDUCTION_JOINT = 4_940.0

  # Arkansas IRA Exclusion amount
  ARKANSAS_IRA_EXCLUSION_LIMIT = 6_000.0

  attr_reader :events, :filing_status, :ira_penalty, :state_ira_exclusion

  def initialize(events:, filing_status: "single", ira_penalty: false, state_ira_exclusion: false)
    @events = events.select { |e| e.date.year == 2026 }
    @filing_status = filing_status.to_s.downcase == "joint" ? "joint" : "single"
    @ira_penalty = ira_penalty
    @state_ira_exclusion = state_ira_exclusion
  end

  # Determines if an income category should be extrapolated (annualized)
  def extrapolated_type?(type)
    ["Ordinary Dividend", "Qualified Dividend", "Interest"].include?(type)
  end

  # Calculates estimations for each quarter cumulatively and extracts incremental values
  def calculate_quarters
    quarter_results = {}
    
    cumulative_fed_net_due_paid = 0.0
    cumulative_state_net_due_paid = 0.0
    previous_cumulative_fed_liability = 0.0
    previous_cumulative_state_liability = 0.0

    %w[Q1 Q2 Q3 Q4].each do |q|
      month_range = TaxPeriods::QUARTER_MONTHS[q]
      end_month = month_range.end
      
      # Cumulative events up to the end of this quarter
      cumulative_events = events.select { |e| e.date.month <= end_month }
      
      # Calculate cumulative annualized metrics
      cumulative_metrics = calculate_period(cumulative_events, end_month)

      # Actual income and withholdings in this specific quarter
      quarter_events = events.select { |e| month_range.cover?(e.date.month) }
      actual_income = Hash.new(0.0)
      IncomeReceived::INCOME_TYPES.each { |t| actual_income[t] = 0.0 }
      actual_fed_withheld = 0.0
      actual_state_withheld = 0.0
      
      quarter_events.each do |e|
        type = e.type
        gross = e.gross_amount || 0.0
        fed = e.federal_withholding || 0.0
        state = e.state_withholding || 0.0

        actual_income[type] += gross if actual_income.key?(type)
        actual_fed_withheld += fed
        actual_state_withheld += state
      end
      total_actual_income = actual_income.values.sum

      # Tax liabilities allocated to this specific quarter (incremental liability)
      fed_liability = [cumulative_metrics[:cumulative_federal_liability] - previous_cumulative_fed_liability, 0.0].max
      state_liability = [cumulative_metrics[:cumulative_state_liability] - previous_cumulative_state_liability, 0.0].max

      # Net payment due for this specific quarter (incremental net due)
      fed_net_due = [cumulative_metrics[:cumulative_federal_net_due] - cumulative_fed_net_due_paid, 0.0].max
      state_net_due = [cumulative_metrics[:cumulative_state_net_due] - cumulative_state_net_due_paid, 0.0].max

      # Update cumulative payments made and liabilities
      cumulative_fed_net_due_paid += fed_net_due
      cumulative_state_net_due_paid += state_net_due
      previous_cumulative_fed_liability = cumulative_metrics[:cumulative_federal_liability]
      previous_cumulative_state_liability = cumulative_metrics[:cumulative_state_liability]

      quarter_results[q] = {
        actual_income: actual_income,
        total_actual_income: total_actual_income,
        actual_federal_withheld: actual_fed_withheld,
        actual_state_withheld: actual_state_withheld,
        
        federal_tax_liability: fed_liability,
        state_tax_liability: state_liability,
        
        federal_net_due: fed_net_due,
        state_net_due: state_net_due,
        total_net_due: fed_net_due + state_net_due,
        
        # Details exposed for the view template
        federal_breakdown: cumulative_metrics[:federal_breakdown],
        state_breakdown: cumulative_metrics[:state_breakdown],
        annualized_total_income: cumulative_metrics[:annualized_total_income],
        annualized_federal_tax: cumulative_metrics[:annualized_federal_tax],
        annualized_state_tax: cumulative_metrics[:annualized_state_tax],
        
        cumulative_details: cumulative_metrics
      }
    end

    quarter_results
  end

  # Calculates estimation for the whole year (YTD)
  def calculate_ytd
    res = calculate_period(events, 12)
    {
      actual_income: res[:actual_income],
      total_actual_income: res[:total_actual_income],
      actual_federal_withheld: res[:actual_federal_withheld],
      actual_state_withheld: res[:actual_state_withheld],
      
      federal_tax_liability: res[:cumulative_federal_liability],
      state_tax_liability: res[:cumulative_state_liability],
      
      federal_net_due: res[:cumulative_federal_net_due],
      state_net_due: res[:cumulative_state_net_due],
      total_net_due: res[:cumulative_federal_net_due] + res[:cumulative_state_net_due],
      
      federal_breakdown: res[:federal_breakdown],
      state_breakdown: res[:state_breakdown],
      annualized_total_income: res[:annualized_total_income],
      annualized_federal_tax: res[:annualized_federal_tax],
      annualized_state_tax: res[:annualized_state_tax],
      
      cumulative_details: res
    }
  end

  private

  def calculate_period(period_events, num_months)
    multiplier = 12.0 / num_months
    fraction_of_year = num_months / 12.0

    # 1. Sum up actual cumulative income in the period
    actual_income = Hash.new(0.0)
    IncomeReceived::INCOME_TYPES.each { |t| actual_income[t] = 0.0 }
    
    actual_federal_withheld = 0.0
    actual_state_withheld = 0.0

    period_events.each do |e|
      type = e.type
      gross = e.gross_amount || 0.0
      fed = e.federal_withholding || 0.0
      state = e.state_withholding || 0.0

      actual_income[type] += gross if actual_income.key?(type)
      actual_federal_withheld += fed
      actual_state_withheld += state
    end

    total_actual_income = actual_income.values.sum

    # 2. Annualize the income to compute annual tax liability
    # Use database-configured IncomeSource estimation if available, otherwise fall back to old type-based extrapolation.
    annualized_income = Hash.new(0.0)
    IncomeReceived::INCOME_TYPES.each { |t| annualized_income[t] = 0.0 }

    events_by_source = period_events.group_by(&:source)

    events_by_source.each do |source_name, source_events|
      income_source = IncomeSource.find_by(name: source_name)

      if income_source
        est = income_source.yearly_estimation(source_events, year: 2026)
        estimated_yearly_income = est[:estimated_yearly_income]

        actual_by_type = source_events.group_by(&:type).transform_values { |evs| evs.sum(&:gross_amount) }
        total_actual_source = actual_by_type.values.sum

        if total_actual_source > 0
          actual_by_type.each do |type, actual_amount|
            proportion = actual_amount / total_actual_source
            annualized_income[type] += estimated_yearly_income * proportion
          end
        end
      else
        source_events.each do |e|
          type = e.type
          gross = e.gross_amount || 0.0
          if extrapolated_type?(type)
            annualized_income[type] += gross * multiplier
          else
            annualized_income[type] += gross
          end
        end
      end
    end
    
    # 3. Calculate Federal Taxes (Annualized)
    fed_details = calculate_annual_federal(annualized_income)
    
    # 4. Calculate State Taxes (Arkansas) (Annualized)
    state_details = calculate_annual_state(annualized_income)

    # 5. De-annualize to get the period's cumulative tax liability
    cumulative_federal_liability = fed_details[:total_tax] * fraction_of_year
    cumulative_state_liability = state_details[:total_tax] * fraction_of_year

    # 6. Compute Cumulative Net Estimated Tax Payment Due
    cumulative_federal_net_due = [cumulative_federal_liability - actual_federal_withheld, 0.0].max
    cumulative_state_net_due = [cumulative_state_liability - actual_state_withheld, 0.0].max

    {
      actual_income: actual_income,
      total_actual_income: total_actual_income,
      actual_federal_withheld: actual_federal_withheld,
      actual_state_withheld: actual_state_withheld,
      
      # Annualized values for display
      annualized_total_income: annualized_income.values.sum,
      annualized_federal_tax: fed_details[:total_tax],
      annualized_state_tax: state_details[:total_tax],

      # Cumulative liabilities for the period
      cumulative_federal_liability: cumulative_federal_liability,
      cumulative_state_liability: cumulative_state_liability,
      
      # Detailed worksheets scaled to the period duration
      federal_breakdown: fed_details.transform_values { |v| v.is_a?(Numeric) ? v * fraction_of_year : v },
      state_breakdown: state_details.transform_values { |v| v.is_a?(Numeric) ? v * fraction_of_year : v },

      # Cumulative net due
      cumulative_federal_net_due: cumulative_federal_net_due,
      cumulative_state_net_due: cumulative_state_net_due
    }
  end

  def calculate_annual_federal(income)
    w2 = income["W2"]
    se_gross = income["1099"]
    ordinary_div = income["Ordinary Dividend"]
    qualified_div = income["Qualified Dividend"]
    ira = income["IRA Distribution"]
    cap_gain = income["Capital Gain"]
    interest = income["Interest"]

    # 1. SECA Tax calculation
    # Net SE income is 92.35% of gross SE
    net_se_income = se_gross * 0.9235
    
    # Social Security capped at $176,100
    # W2 wages count first against the cap
    ss_wage_limit = 176_100.0
    ss_taxable_se = [net_se_income, [ss_wage_limit - w2, 0.0].max].min
    
    seca_ss = ss_taxable_se * 0.124
    seca_medicare = net_se_income * 0.029
    seca_tax = seca_ss + seca_medicare

    # 50% of SECA tax is deductible from gross income
    seca_deduction = seca_tax * 0.5

    # 2. Adjusted Gross Income (AGI)
    # AGI = all gross income - SECA deduction
    gross_total = w2 + se_gross + ordinary_div + qualified_div + ira + cap_gain + interest
    agi = gross_total - seca_deduction

    # 3. Taxable Income
    # Standard deduction
    std_deduction = filing_status == "joint" ? FEDERAL_STANDARD_DEDUCTION_JOINT : FEDERAL_STANDARD_DEDUCTION_SINGLE
    
    # We split taxable income into:
    # - Ordinary Taxable Income (OTI)
    # - Capital Gains Taxable Income (CGTI) (qualified dividends + long term capital gains)
    # Ordinary income includes: W2, 1099, Ordinary Dividends, IRA, Interest.
    # We deduct the standard deduction and SECA deduction first from Ordinary Income, then if any remains, from Capital Gains.
    ordinary_gross = w2 + se_gross + ordinary_div + ira + interest
    cap_gains_gross = qualified_div + cap_gain

    ordinary_deductions = std_deduction + seca_deduction

    if ordinary_gross >= ordinary_deductions
      ordinary_taxable = ordinary_gross - ordinary_deductions
      cap_gains_taxable = cap_gains_gross
    else
      remaining_deduction = ordinary_deductions - ordinary_gross
      ordinary_taxable = 0.0
      cap_gains_taxable = [cap_gains_gross - remaining_deduction, 0.0].max
    end

    total_taxable = ordinary_taxable + cap_gains_taxable

    # 4. Income Tax Calculations
    # A. Tax on Ordinary Taxable Income
    brackets_ord = filing_status == "joint" ? FEDERAL_ORDINARY_JOINT : FEDERAL_ORDINARY_SINGLE
    tax_ordinary = calculate_bracket_tax(ordinary_taxable, brackets_ord)

    # B. Tax on Capital Gains (Qualified Dividends + LT Capital Gains) stacked on Ordinary
    brackets_cg = filing_status == "joint" ? FEDERAL_CAP_GAINS_JOINT : FEDERAL_CAP_GAINS_SINGLE
    tax_cap_gains = calculate_stacked_tax(ordinary_taxable, cap_gains_taxable, brackets_cg)

    # 5. NIIT Tax (3.8%)
    # Net investment income includes: ordinary dividends, qualified dividends, capital gains, interest
    net_investment_income = ordinary_div + qualified_div + cap_gain + interest
    niit_tax = calculate_niit_tax(agi, net_investment_income)

    # 6. IRA Early Withdrawal Penalty (10%)
    ira_penalty_tax = ira_penalty ? (ira * 0.10) : 0.0

    # 7. Additional Medicare Tax (0.9%)
    add_medicare_tax = calculate_additional_medicare(w2, net_se_income)

    total_federal_tax = tax_ordinary + tax_cap_gains + seca_tax + niit_tax + ira_penalty_tax + add_medicare_tax

    {
      total_tax: total_federal_tax,
      ordinary_tax: tax_ordinary,
      cap_gains_tax: tax_cap_gains,
      seca_tax: seca_tax,
      niit_tax: niit_tax,
      ira_penalty_tax: ira_penalty_tax,
      additional_medicare_tax: add_medicare_tax,
      agi: agi,
      taxable_income: total_taxable
    }
  end

  def calculate_annual_state(income)
    w2 = income["W2"]
    se_gross = income["1099"]
    ordinary_div = income["Ordinary Dividend"]
    qualified_div = income["Qualified Dividend"]
    ira = income["IRA Distribution"]
    cap_gain = income["Capital Gain"]
    interest = income["Interest"]

    # Arkansas rules:
    # 1. Ordinary & Qualified Dividends treated as ordinary income.
    # 2. Capital Gains gets a 50% exemption.
    state_taxable_cap_gain = cap_gain * 0.50

    # 3. IRA Distribution retirement exclusion ($6,000 max if age 59.5+ or Inherited IRA)
    state_taxable_ira = ira
    if state_ira_exclusion
      state_taxable_ira = [ira - ARKANSAS_IRA_EXCLUSION_LIMIT, 0.0].max
    end

    # 4. Interest taxed as ordinary.
    # Arkansas Gross/AGI for tax calculation:
    state_gross = w2 + se_gross + ordinary_div + qualified_div + state_taxable_ira + state_taxable_cap_gain + interest

    # Arkansas standard deduction
    std_deduction = filing_status == "joint" ? ARKANSAS_STANDARD_DEDUCTION_JOINT : ARKANSAS_STANDARD_DEDUCTION_SINGLE
    state_taxable_income = [state_gross - std_deduction, 0.0].max

    # Standard progressive rate calculation
    state_income_tax = calculate_bracket_tax(state_taxable_income, ARKANSAS_BRACKETS)

    {
      total_tax: state_income_tax,
      taxable_income: state_taxable_income,
      ira_exclusion_applied: state_ira_exclusion ? [ira, ARKANSAS_IRA_EXCLUSION_LIMIT].min : 0.0,
      cap_gains_exemption_applied: cap_gain * 0.50
    }
  end

  def calculate_bracket_tax(taxable_income, brackets)
    return 0.0 if taxable_income <= 0

    tax = 0.0
    previous_limit = 0.0

    brackets.each do |bracket|
      limit = bracket[:limit]
      rate = bracket[:rate]

      if taxable_income > limit
        tax += (limit - previous_limit) * rate
        previous_limit = limit
      else
        tax += (taxable_income - previous_limit) * rate
        break
      end
    end
    tax
  end

  def calculate_stacked_tax(base_income, stacked_income, brackets)
    return 0.0 if stacked_income <= 0

    total_income = base_income + stacked_income
    tax_on_total = calculate_bracket_tax(total_income, brackets)
    tax_on_base = calculate_bracket_tax(base_income, brackets)
    
    [tax_on_total - tax_on_base, 0.0].max
  end

  def calculate_niit_tax(magi, net_investment_income)
    threshold = filing_status == "joint" ? 250_000.0 : 200_000.0
    excess_agi = magi - threshold
    return 0.0 if excess_agi <= 0

    taxable_nii = [net_investment_income, excess_agi].min
    taxable_nii * 0.038
  end

  def calculate_additional_medicare(w2, net_se_income)
    threshold = filing_status == "joint" ? 250_000.0 : 200_000.0
    total_earned = w2 + net_se_income
    excess = total_earned - threshold
    return 0.0 if excess <= 0
    excess * 0.009
  end
end
