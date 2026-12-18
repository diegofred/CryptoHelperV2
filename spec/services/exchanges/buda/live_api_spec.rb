require "rails_helper"

# Live integration tests against the real Buda API.
# Run explicitly with: bundle exec rspec -t live_api
RSpec.describe "Buda REST client against the live API", :live_api do
  subject(:adapter) { Exchanges::Buda::Adapter.new }

  describe "#fetch_markets" do
    it "returns normalized markets with BigDecimal values" do
      markets = adapter.fetch_markets

      expect(markets).not_to be_empty
      btc_clp = markets.find { |m| m.market_id == "BTC-CLP" }
      expect(btc_clp).to be_present
      expect(btc_clp.base_currency).to eq("BTC")
      expect(btc_clp.maker_fee).to be_positive
      expect(btc_clp.minimum_order_amount).to be_a(BigDecimal)
    end
  end

  describe "#fetch_tickers" do
    it "returns tickers for all markets" do
      tickers = adapter.fetch_tickers

      expect(tickers).not_to be_empty
      expect(tickers.first).to be_a(Exchanges::TickerData)
    end
  end

  describe "#fetch_ticker" do
    it "returns a ticker for a known market" do
      ticker = adapter.fetch_ticker("BTC-CLP")

      expect(ticker.market_id).to eq("BTC-CLP")
      expect(ticker.last_price).to be_a(BigDecimal)
      expect(ticker.last_price).to be_positive
    end
  end

  describe "#fetch_order_book" do
    it "returns sorted bids and asks as BigDecimal levels" do
      book = adapter.fetch_order_book("BTC-CLP")

      expect(book.market_id).to eq("BTC-CLP")
      expect(book.bids).not_to be_empty
      expect(book.asks).not_to be_empty
      expect(book.bids.first[0]).to be_a(BigDecimal)
      expect(book.bids.map(&:first)).to eq(book.bids.map(&:first).sort.reverse)
      expect(book.asks.map(&:first)).to eq(book.asks.map(&:first).sort)
    end
  end
end
