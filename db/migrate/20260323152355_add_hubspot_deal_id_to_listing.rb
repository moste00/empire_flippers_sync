class AddHubspotDealIdToListing < ActiveRecord::Migration[8.1]
  def change
    add_column :listings, :hubspot_deal_id, :string
    add_column :listings, :hubspot_synced_at, :datetime
  end
end
