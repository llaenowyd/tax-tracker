class IncomeSource < ApplicationRecord
  self.primary_key = :name

  PERIODICITIES = %w[biweekly monthly quarterly annual ad_hoc].freeze

  validates :name, presence: true, uniqueness: true
  validates :periodicity, presence: true, inclusion: { in: PERIODICITIES }
  validate :end_date_after_start_date

  def to_param
    Base64.urlsafe_encode64(name, padding: false)
  end

  private

  def end_date_after_start_date
    return if start_date.blank? || end_date.blank?

    if end_date < start_date
      errors.add(:end_date, "must be after or equal to the start date")
    end
  end
end
