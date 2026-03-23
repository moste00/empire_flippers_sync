class SyncEmpireFlippersToDb
  LISTINGS_URL = "https://api.empireflippers.com/api/v1/listings/list"

  def self.call
    new.sync_listings
  end

  def sync_listings
    # first page
    response = HTTParty.get(LISTINGS_URL, query: { listing_status: "For Sale" })
    sync_db(response)
    # TODO: quick and diry way to comply with the 1 request/sec rate limit for the free non-auth API
    # PLEASE refactor later to exploit the scheduler infra for that
    sleep 1
    # remaining pages
    remaining_pages = response["data"]["pages"] - 1
    remaining_pages.times do |page|
      response = HTTParty.get(LISTINGS_URL, query: { listing_status: "For Sale", page: page + 2 })
      sync_db(response)
      sleep 1
    end
  end

  private

  def sync_db(response)
    listings = response["data"]["listings"]
    listings.each do |listing|
      Listing.upsert(
        {
          name: "Listing #{listing["listing_number"]}",
          price: listing["listing_price"],
          close_date: Time.now + 30.day,
          description: listing["summary"],
          ext_id: listing["id"]
        },
        unique_by: :ext_id
      )
    end
  end
end
