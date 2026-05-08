class ChangeColumnDefaultInPatients < ActiveRecord::Migration[8.1]
  def change
        change_column_default :patients, :fills, from: nil, to: 0
        change_column_default :patients, :value, from: nil, to: 0
  end
end
