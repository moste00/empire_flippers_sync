require "hubspot-api-client"

class SyncDbToHubspot
  def self.call
    new.sync_listings
  end
  MAX_HUBSPOT_BATCH_LIMIT = 100
  def sync_listings
    existing_deals.each_slice(MAX_HUBSPOT_BATCH_LIMIT) { |deals|
      update_deals(deals)
    }
    new_deals.each_slice(MAX_HUBSPOT_BATCH_LIMIT) { |deals|
      create_deals(deals)
    }
  end

  def existing_deals
    Listing.where.not(hubspot_deal_id: nil).where("updated_at > hubspot_synced_at")
  end

  def new_deals
    Listing.where(hubspot_deal_id: nil)
  end

  def update_deals(listings)
    inputs = listings.map do |listing|
      {
        id: listing.hubspot_deal_id,
        properties: properties_of(listing)
      }
    end

    client.crm.deals.batch_api.update(
      batch_input_simple_public_object_batch_input:
        { inputs: inputs }
    )

    listings.each do |listing|
      listing.update_columns(hubspot_synced_at: Time.now)
    end

  rescue ::Hubspot::Crm::Deals::ApiError => e
    body = JSON.parse(e.response_body) rescue {}
    Rails.logger.error("[Hubspot] update_deals failed: #{body['message'] || e.message}")
  end

  def create_deals(listings)
    inputs = listings.map do |listing|
      {
        properties: properties_of(listing)
      }
    end


    response = client.crm.deals.batch_api.create(
        batch_input_simple_public_object_batch_input_for_create:
          { inputs: inputs }
      )

    deal_id_by_name = response.results.index_by { |r| r.properties["dealname"] }.transform_values(&:id)

    listings.each do |listing|
      deal_id = deal_id_by_name[listing.name]
      listing.update_columns(hubspot_deal_id: deal_id, hubspot_synced_at: Time.now) if deal_id
    end

  rescue ::Hubspot::Crm::Deals::ApiError => e
    body = JSON.parse(e.response_body) rescue {}
    Rails.logger.error("[Hubspot] create_deals failed: #{body['message'] || e.message}")
  end

  def properties_of(listing)
    {
      dealname:    listing.name,
      amount:      listing.price.to_s,
      description: listing.description,
      closedate:   to_hs_timestamp(listing.close_date)
    }
  end

  def client
    @client ||= Hubspot::Client.new(access_token: ENV["HUBSPOT_ACCESS_TOKEN"])
  end

  def to_hs_timestamp(date)
    return nil if date.nil?
    (date.to_time.to_i * 1000).to_s  # HubSpot expects milliseconds since epoch
  end
end
