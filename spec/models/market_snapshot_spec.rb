require "rails_helper"

RSpec.describe MarketSnapshot, type: :model do
  describe "associations and validations" do
    it "belongs to a market and requires captured_at" do
      snapshot = build(:market_snapshot, captured_at: nil)

      expect(snapshot).not_to be_valid
      expect(snapshot.errors[:captured_at]).to be_present
    end
  end

  describe ".latest_per_market" do
    it "returns only the newest snapshot per market" do
      market = create(:market)
      create(:market_snapshot, market: market, captured_at: 2.minutes.ago)
      newest = create(:market_snapshot, market: market, captured_at: 1.minute.ago)
      other = create(:market, market_id: "ETH-CLP", base_currency: "ETH")
      create(:market_snapshot, market: other, captured_at: 30.seconds.ago)

      expect(described_class.latest_per_market.map(&:id)).to contain_exactly(newest.id, described_class.last.id)
    end
  end

  describe "#spread" do
    it "computes ask minus bid" do
      snapshot = build(:market_snapshot, best_bid: d("100"), best_ask: d("101"))

      expect(snapshot.spread).to eq(d("1"))
    end

    it "returns nil without both sides" do
      expect(build(:market_snapshot, best_bid: nil).spread).to be_nil
    end
  end

  describe "#spread_percentage" do
    it "computes spread relative to bid" do
      snapshot = build(:market_snapshot, best_bid: d("100"), best_ask: d("101"))

      expect(snapshot.spread_percentage).to eq(d("1"))
    end
  end

  describe ".from_ticker_data" do
    it "maps TickerData fields" do
      market = create(:market)
      ticker = Exchanges::TickerData.new(
        market_id: "BTC-CLP", last_price: d("879789.0"), best_bid: d("879658.0"),
        best_ask: d("876531.11"), volume: d("102.0"), captured_at: Time.zone.now
      )

      snapshot = described_class.from_ticker_data(ticker, market: market)

      expect(snapshot).to be_a_new(described_class)
      expect(snapshot.best_bid).to eq(d("879658.0"))
      expect(snapshot.market).to eq(market)
    end
  end
end
