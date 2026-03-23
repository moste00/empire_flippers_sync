class AddExtIdToListing < ActiveRecord::Migration[8.1]
  def change
    add_column :listings, :ext_id, :string
    add_index :listings, :ext_id, unique: true
  end
end
