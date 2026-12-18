require "rails_helper"

RSpec.describe MarketData::StreamProcess do
  subject(:process) do
    described_class.new(
      websocket_client: websocket_client,
      order_book_client: order_book_client,
      manager: manager,
      synchronizer: synchronizer,
      persist_interval: 0.05,
      snapshot_interval: 0.1,
      seed_delay: 0.05,
      logger: Logger.new(StringIO.new)
    )
  end

  let(:websocket_client) { instance_double(Exchanges::Buda::WebsocketClient) }
  let(:order_book_client) { instance_double(Exchanges::Buda::OrderBook) }
  let(:manager) { MarketData::OrderBookManager.new }
  let(:synchronizer) { instance_double(MarketData::Synchronizer) }
  let(:market) { create(:market) }

  before do
    allow(synchronizer).to receive(:markets_to_collect).and_return([ market ])
  end

  def run_in_thread
    allow(websocket_client).to receive(:stream) do |_ids, handler:, on_open:|
      on_open.call
      handler.call(book_sync_event)
      sleep(0.3)
      raise Exchanges::Buda::WebsocketClient::ConnectionError, "dropped"
    end
    allow(process).to receive(:loop).and_yield.and_yield

    thread = Thread.new { process.run }
    sleep(0.6)
    thread
  end

  def book_sync_event
    {
      ev: "book-sync", ts: BigDecimal("1700000000.1"), mk: "BTC-CLP",
      payload: { "ev" => "book-sync", "mk" => "BTC-CLP",
                 "order_book" => { "bids" => [ [ "100", "1" ] ], "asks" => [ [ "101", "2" ] ] } }
    }
  end

  it "persists current state and historical snapshots, then recovers" do
    allow(order_book_client).to receive(:fetch_order_book).and_raise(Exchanges::Buda::ApiError, "down")

    run_in_thread
    sleep(0.2)

    current = CurrentOrderBook.find_by(market: market)
    expect(current).to be_present
    expect(current).to be_synchronized
    expect(current.bids_levels).to eq([ [ d("100"), d("1") ] ])

    expect(OrderBookSnapshot.where(market: market).count).to be >= 1
  end

  it "seeds books from REST on connect when available" do
    rest_book = Exchanges::OrderBookData.new(
      market_id: "BTC-CLP", bids: [ [ d("99"), d("5") ] ], asks: [ [ d("102"), d("5") ] ],
      captured_at: Time.current
    )
    allow(order_book_client).to receive(:fetch_order_book).and_return(rest_book)

    run_in_thread
    sleep(0.2)

    current = CurrentOrderBook.find_by(market: market)
    expect(current.bids_levels).to eq([ [ d("99"), d("5") ] ])
  end

  it "marks books unsynchronized after a disconnection" do
    allow(order_book_client).to receive(:fetch_order_book).and_raise(Exchanges::Buda::ApiError, "down")

    run_in_thread
    sleep(0.4)

    expect(manager.synchronized?("BTC-CLP")).to be(false)
  end
end
