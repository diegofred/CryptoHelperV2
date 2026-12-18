require "rails_helper"

RSpec.describe MarketData::Collector do
  subject(:collector) { described_class.new(adapter: adapter, synchronizer: synchronizer) }

  let(:adapter) { instance_double(Exchanges::Buda::Adapter) }
  let(:synchronizer) { instance_double(MarketData::Synchronizer) }
  let!(:market) { create(:market) }

  describe "#collect_tickers" do
    let(:ticker) do
      Exchanges::TickerData.new(
        market_id: "BTC-CLP", last_price: d("879789.0"), best_bid: d("879658.0"),
        best_ask: d("876531.11"), volume: d("102.0"), captured_at: Time.current
      )
    end

    before do
      allow(synchronizer).to receive(:markets_to_collect).and_return([ market ])
      allow(adapter).to receive(:fetch_ticker).with("BTC-CLP").and_return(ticker)
    end

    it "persists one MarketSnapshot per selected market" do
      expect { collector.collect_tickers }.to change(MarketSnapshot, :count).by(1)

      snapshot = MarketSnapshot.last
      expect(snapshot.market).to eq(market)
      expect(snapshot.best_bid).to eq(d("879658.0"))
    end

    it "continues after API errors on individual markets" do
      allow(adapter).to receive(:fetch_ticker).with("BTC-CLP")
        .and_raise(Exchanges::Buda::ApiError, "500")

      expect(collector.collect_tickers).to eq([])
    end
  end

  describe "#collect_order_book" do
    let(:book) do
      Exchanges::OrderBookData.new(
        market_id: "BTC-CLP",
        bids: [ [ d("821580.0"), d("0.25667389") ] ],
        asks: [ [ d("836677.14"), d("0.447349") ] ],
        captured_at: Time.current
      )
    end

    before do
      allow(synchronizer).to receive(:markets_to_collect).and_return([ market ])
      allow(adapter).to receive(:fetch_order_book).with("BTC-CLP").and_return(book)
    end

    it "persists a synchronized OrderBookSnapshot" do
      expect { collector.collect_order_books }.to change(OrderBookSnapshot, :count).by(1)

      snapshot = OrderBookSnapshot.last
      expect(snapshot).to be_synchronized
      expect(snapshot.bids_levels).to eq([ [ d("821580.0"), d("0.25667389") ] ])
    end

    it "continues after API errors on individual markets" do
      allow(adapter).to receive(:fetch_order_book).with("BTC-CLP")
                                                    .and_raise(Exchanges::Buda::ApiError, "500")

      expect(collector.collect_order_books).to eq([])
    end
  end
end
