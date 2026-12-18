require "rails_helper"

RSpec.describe CurrentOrderBook do
  describe ".latest_per_market" do
    it "prefers the current book when it is fresher" do
      market = create(:market)
      create(:order_book_snapshot, market: market, captured_at: 1.minute.ago)
      create(:current_order_book, market: market, captured_at: 5.seconds.ago)

      expect(described_class.latest_per_market.map(&:class).uniq).to eq([ described_class ])
    end

    it "falls back to the REST snapshot when it is fresher (WS process dead)" do
      market = create(:market)
      snapshot = create(:order_book_snapshot, market: market, captured_at: 5.seconds.ago)
      create(:current_order_book, market: market, captured_at: 1.hour.ago)

      expect(described_class.latest_per_market.map(&:id)).to include(snapshot.id)
    end
  end
end
