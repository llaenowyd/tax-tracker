class CreateIncomeSources < ActiveRecord::Migration[7.2]
  def change
    create_table :income_sources, id: false do |t|
      t.string :name, null: false, primary_key: true
      t.string :periodicity, null: false
      t.date :start_date
      t.date :end_date

      t.timestamps
    end
  end
end
