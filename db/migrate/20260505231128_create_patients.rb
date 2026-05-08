class CreatePatients < ActiveRecord::Migration[8.1]
  def change
    create_table :patients do |t|
      t.string :name
      t.integer :fills
      t.integer :value

      t.timestamps
    end
  end
end
