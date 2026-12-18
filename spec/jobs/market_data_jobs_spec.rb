require "rails_helper"

RSpec.describe CollectTickersJob do
  it "delegates to the collector" do
    collector = instance_double(MarketData::Collector)
    allow(collector).to receive(:collect_tickers)

    described_class.new.perform(collector: collector)

    expect(collector).to have_received(:collect_tickers)
  end
end

RSpec.describe CollectOrderBooksJob do
  it "delegates to the collector" do
    collector = instance_double(MarketData::Collector)
    allow(collector).to receive(:collect_order_books)

    described_class.new.perform(collector: collector)

    expect(collector).to have_received(:collect_order_books)
  end
end

RSpec.describe PruneSnapshotsJob do
  it "deletes snapshots older than the retention window" do
    market = create(:market)
    old = create(:market_snapshot, market: market, captured_at: 40.days.ago)
    create(:market_snapshot, market: market, captured_at: 10.days.ago)
    old_book = create(:order_book_snapshot, market: market, captured_at: 40.days.ago)

    described_class.new.perform(retention_days: 30)

    expect(MarketSnapshot.exists?(old.id)).to be(false)
    expect(OrderBookSnapshot.exists?(old_book.id)).to be(false)
    expect(MarketSnapshot.count).to eq(1)
  end
end
