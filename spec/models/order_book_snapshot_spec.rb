require "rails_helper"

RSpec.describe OrderBookSnapshot, type: :model do
  describe "JSONB round trip preserves BigDecimal precision" do
    it "stores and reloads levels as BigDecimal string pairs" do
      market = create(:market)
      book = Exchanges::OrderBookData.new(
        market_id: "BTC-CLP",
        bids: [ [ d("821580.0"), d("0.25667389") ] ],
        asks: [ [ d("836677.14"), d("0.447349") ] ],
        captured_at: Time.zone.now
      )

      described_class.from_order_book_data(book, market: market).save!
      reloaded = described_class.last

      expect(reloaded.bids_levels).to eq([ [ d("821580.0"), d("0.25667389") ] ])
      expect(reloaded.asks_levels).to eq([ [ d("836677.14"), d("0.447349") ] ])
      expect(reloaded).to be_synchronized
    end
  end

  describe ".latest_for" do
    it "returns the newest snapshot for a market" do
      market = create(:market)
      create(:order_book_snapshot, market: market, captured_at: 2.minutes.ago)
      newest = create(:order_book_snapshot, market: market, captured_at: 1.minute.ago)

      expect(described_class.latest_for(market)).to eq(newest)
    end
  end
end
