require "test_helper"

class IncomeSourceTest < ActiveSupport::TestCase
  test "valid income source with only required fields is valid" do
    source = IncomeSource.new(name: "W2 Income A", periodicity: "biweekly")
    assert source.valid?
  end

  test "valid income source with all fields is valid" do
    source = IncomeSource.new(
      name: "W2 Income B",
      periodicity: "monthly",
      start_date: Date.new(2026, 1, 1),
      end_date: Date.new(2026, 12, 31)
    )
    assert source.valid?
  end

  test "invalid without name" do
    source = IncomeSource.new(periodicity: "biweekly")
    assert_not source.valid?
    assert_includes source.errors[:name], "can't be blank"
  end

  test "invalid without periodicity" do
    source = IncomeSource.new(name: "W2 Income C")
    assert_not source.valid?
    assert_includes source.errors[:periodicity], "can't be blank"
  end

  test "invalid with invalid periodicity" do
    source = IncomeSource.new(name: "W2 Income D", periodicity: "invalid_period")
    assert_not source.valid?
    assert_includes source.errors[:periodicity], "is not included in the list"
  end

  test "uniqueness of name" do
    IncomeSource.create!(name: "Duplicate Name", periodicity: "monthly")
    duplicate = IncomeSource.new(name: "Duplicate Name", periodicity: "biweekly")
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:name], "has already been taken"
  end

  test "end date before start date is invalid" do
    source = IncomeSource.new(
      name: "Bad Dates",
      periodicity: "monthly",
      start_date: Date.new(2026, 6, 1),
      end_date: Date.new(2026, 5, 31)
    )
    assert_not source.valid?
    assert_includes source.errors[:end_date], "must be after or equal to the start date"
  end

  test "end date equal to start date is valid" do
    source = IncomeSource.new(
      name: "Same Dates",
      periodicity: "monthly",
      start_date: Date.new(2026, 6, 1),
      end_date: Date.new(2026, 6, 1)
    )
    assert source.valid?
  end

  test "estimate_yearly_income returns 0.0 when there are no events" do
    source = IncomeSource.new(name: "Monthly Job", periodicity: "monthly")
    assert_equal 0.0, source.estimate_yearly_income([])
  end

  test "estimate_yearly_income projects monthly income" do
    source = IncomeSource.new(name: "Monthly Job", periodicity: "monthly")
    events = [
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 1, 15), source: "Monthly Job", gross_amount: 5000.0 }),
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 2, 15), source: "Monthly Job", gross_amount: 5000.0 })
    ]
    assert_equal 60000.0, source.estimate_yearly_income(events)
  end

  test "estimate_yearly_income scales based on active dates" do
    source = IncomeSource.new(
      name: "Seasonal Job",
      periodicity: "monthly",
      start_date: Date.new(2026, 6, 1),
      end_date: Date.new(2026, 12, 31)
    )
    events = [
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 6, 15), source: "Seasonal Job", gross_amount: 4000.0 })
    ]
    assert_equal 28000.0, source.estimate_yearly_income(events)
  end

  test "estimate_yearly_income handles ad_hoc periodicity without projection" do
    source = IncomeSource.new(name: "Gig Work", periodicity: "ad_hoc")
    events = [
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 1, 15), source: "Gig Work", gross_amount: 150.0 }),
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 3, 20), source: "Gig Work", gross_amount: 300.0 })
    ]
    assert_equal 450.0, source.estimate_yearly_income(events)
  end

  test "estimate_yearly_income infers multiple events per period" do
    source = IncomeSource.new(name: "Double Monthly Job", periodicity: "monthly")
    events = [
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 1, 5), source: "Double Monthly Job", gross_amount: 1000.0 }),
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 1, 20), source: "Double Monthly Job", gross_amount: 1000.0 }),
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 2, 5), source: "Double Monthly Job", gross_amount: 1000.0 }),
      TenNinetyNineIncomeReceived.new(data: { date: Date.new(2026, 2, 20), source: "Double Monthly Job", gross_amount: 1000.0 })
    ]
    assert_equal 24000.0, source.estimate_yearly_income(events)
  end
end
