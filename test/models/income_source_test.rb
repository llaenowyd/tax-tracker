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
end
