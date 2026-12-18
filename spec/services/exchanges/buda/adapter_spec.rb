require "rails_helper"

RSpec.describe Exchanges::Buda::Adapter do
  subject(:adapter) { described_class.new(markets: markets, tickers: tickers, order_book: order_book) }

  let(:markets) { instance_double(Exchanges::Buda::Markets) }
  let(:tickers) { instance_double(Exchanges::Buda::Tickers) }
  let(:order_book) { instance_double(Exchanges::Buda::OrderBook) }

  it "implements the exchange adapter interface" do
    expect(described_class).to be < Exchanges::Adapter
  end

  describe "#fetch_markets" do
    it "delegates and returns normalized market data" do
      result = [ instance_double(Exchanges::MarketData) ]
      allow(markets).to receive(:fetch_markets).and_return(result)

      expect(adapter.fetch_markets).to eq(result)
    end
  end

  describe "#fetch_tickers" do
    it "delegates to the tickers service" do
      result = [ instance_double(Exchanges::TickerData) ]
      allow(tickers).to receive(:fetch_tickers).and_return(result)

      expect(adapter.fetch_tickers).to eq(result)
    end
  end

  describe "#fetch_ticker" do
    it "delegates with the market id" do
      result = instance_double(Exchanges::TickerData)
      allow(tickers).to receive(:fetch_ticker).with("BTC-CLP").and_return(result)

      expect(adapter.fetch_ticker("BTC-CLP")).to eq(result)
    end
  end

  describe "#fetch_order_book" do
    it "delegates with the market id" do
      result = instance_double(Exchanges::OrderBookData)
      allow(order_book).to receive(:fetch_order_book).with("BTC-CLP").and_return(result)

      expect(adapter.fetch_order_book("BTC-CLP")).to eq(result)
    end
  end

  describe "#subscribe_order_books" do
    it "is not implemented until Slice 5" do
      expect { adapter.subscribe_order_books([ "BTC-CLP" ]) }
        .to raise_error(NotImplementedError, /Slice 5/)
    end
  end
end
