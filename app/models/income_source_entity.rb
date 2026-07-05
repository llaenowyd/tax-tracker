class IncomeSourceEntity < Entity
  def key
    "income_sources"
  end

  def export_data
    IncomeSource.all.map do |source|
      {
        "name" => source.name,
        "periodicity" => source.periodicity,
        "start_date" => source.start_date&.to_s,
        "end_date" => source.end_date&.to_s
      }
    end
  end

  def import_data(data_array)
    IncomeSource.delete_all
    data_array.each do |row|
      IncomeSource.create!(
        name: row["name"],
        periodicity: row["periodicity"],
        start_date: row["start_date"].present? ? Date.parse(row["start_date"]) : nil,
        end_date: row["end_date"].present? ? Date.parse(row["end_date"]) : nil
      )
    end
  end
end
