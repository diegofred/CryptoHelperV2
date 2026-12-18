require "rails_helper"

RSpec.describe MarketData::OrderBookManager do
  subject(:manager) { described_class.new }

  let(:ts) { BigDecimal("1700000000.000001") }

  describe "#apply_sync" do
    it "marks the book synchronized and replaces state" do
      manager.apply_sync("BTC-CLP", [ [ d("100"), d("1") ] ], [ [ d("101"), d("2") ] ], ts)

      expect(manager.synchronized?("BTC-CLP")).to be(true)
      expect(manager.book("BTC-CLP").bids).to eq([ [ d("100"), d("1") ] ])
      expect(manager.book("BTC-CLP").asks).to eq([ [ d("101"), d("2") ] ])
    end

    it "ignores sync events older than the last applied event" do
      manager.apply_sync("BTC-CLP", [ [ d("100"), d("1") ] ], [ [ d("101"), d("2") ] ], ts)
      manager.apply_sync("BTC-CLP", [ [ d("1"), d("1") ] ], [ [ d("2"), d("1") ] ], ts - 10)

      expect(manager.book("BTC-CLP").bids).to eq([ [ d("100"), d("1") ] ])
    end
  end

  describe "#apply_change" do
    before do
      manager.apply_sync(
        "BTC-CLP",
        [ [ d("100"), d("1") ], [ d("99"), d("2") ] ],
        [ [ d("101"), d("1") ], [ d("102"), d("2") ] ],
        ts
      )
    end

    it "increases an existing level" do
      manager.apply_change("BTC-CLP", "bids", d("100"), d("0.5"), ts + 1)

      expect(manager.book("BTC-CLP").bids.first).to eq([ d("100"), d("1.5") ])
    end

    it "creates a new level" do
      manager.apply_change("BTC-CLP", "asks", d("103"), d("3"), ts + 1)

      expect(manager.book("BTC-CLP").asks.last).to eq([ d("103"), d("3") ])
    end

    it "reduces and removes a level when the change is negative" do
      manager.apply_change("BTC-CLP", "bids", d("100"), d("-0.5"), ts + 1)
      expect(manager.book("BTC-CLP").bids.first).to eq([ d("100"), d("0.5") ])

      manager.apply_change("BTC-CLP", "bids", d("100"), d("-1"), ts + 2)
      expect(manager.book("BTC-CLP").bids.first).to eq([ d("99"), d("2") ])
    end

    it "keeps bids descending and asks ascending" do
      manager.apply_change("BTC-CLP", "bids", d("98"), d("5"), ts + 1)

      prices = manager.book("BTC-CLP").bids.map(&:first)
      expect(prices).to eq([ d("100"), d("99"), d("98") ])
    end

    it "rejects changes to unsynchronized books" do
      manager.unsync!("BTC-CLP")

      manager.apply_change("BTC-CLP", "bids", d("100"), d("1"), ts + 1)

      expect(manager.book("BTC-CLP")).to be_nil
    end

    it "discards out-of-order deltas" do
      manager.apply_change("BTC-CLP", "bids", d("100"), d("-1"), ts + 5)
      manager.apply_change("BTC-CLP", "bids", d("100"), d("1"), ts + 1)

      expect(manager.book("BTC-CLP").bids.first).to eq([ d("99"), d("2") ])
    end
  end

  describe "#seed_from_rest" do
    it "marks synchronized and discards deltas older than the seed" do
      seed_ts = BigDecimal("1700000000.5")
      manager.seed_from_rest("BTC-CLP", [ [ d("100"), d("1") ] ], [ [ d("101"), d("1") ] ], Time.current, event_ts: seed_ts)

      manager.apply_change("BTC-CLP", "bids", d("100"), d("-1"), seed_ts - 1)
      manager.apply_change("BTC-CLP", "bids", d("100"), d("2"), seed_ts + 1)

      expect(manager.book("BTC-CLP").bids).to eq([ [ d("100"), d("3") ] ])
    end
  end

  describe "synchronized_market_ids / unsynchronized_market_ids" do
    it "partitions tracked markets" do
      manager.apply_sync("BTC-CLP", [ [ d("100"), d("1") ] ], [ [ d("101"), d("1") ] ], ts)
      manager.track("ETH-CLP")

      expect(manager.synchronized_market_ids).to eq([ "BTC-CLP" ])
      expect(manager.unsynchronized_market_ids).to eq([ "ETH-CLP" ])
    end
  end

  it "never serves an unsynchronized book" do
    manager.track("BTC-CLP")

    expect(manager.book("BTC-CLP")).to be_nil
  end
end
