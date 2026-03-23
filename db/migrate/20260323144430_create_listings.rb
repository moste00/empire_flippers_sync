class CreateListings < ActiveRecord::Migration[8.1]
  def change
    create_table :listings do |t|
      t.string :name
      t.float :price
      t.datetime :close_date
      t.string :description

      t.timestamps
    end
  end
end
