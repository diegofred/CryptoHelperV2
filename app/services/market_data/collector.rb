module MarketData
  # Collects market data over REST and persists snapshots.
  # Tickers arrive in a single request for all markets; order books require
  # one request per market, throttled to stay within Buda's anonymous rate
  # limits (120 req/min, 20 req/s).
  class Collector
    REQUEST_DELAY_SECONDS = Rational(1, 10)

    def initialize(adapter: nil, synchronizer: nil)
      @adapter = adapter || Exchanges::Buda::Adapter.new
      @synchronizer = synchronizer || Synchronizer.new
    end

    def collect_tickers
      @synchronizer.markets_to_collect.filter_map do |market|
        ticker = collect_ticker(market)
        sleep(REQUEST_DELAY_SECONDS)
        ticker
      end
    end

    def collect_ticker(market)
      ticker = @adapter.fetch_ticker(market.market_id)
      MarketSnapshot.from_ticker_data(ticker, market: market).save!
      ticker
    rescue Exchanges::Buda::ApiError => e
      Rails.logger.warn("[market_data] ticker collection failed for #{market.market_id}: #{e.message}")
      nil
    end

    def collect_order_books
      @synchronizer.markets_to_collect.filter_map do |market|
        book = collect_order_book(market)
        sleep(REQUEST_DELAY_SECONDS)
        book
      end
    end

    def collect_order_book(market)
      book = @adapter.fetch_order_book(market.market_id)
      OrderBookSnapshot.from_order_book_data(book, market: market, synchronized: true).save!
      book
    rescue Exchanges::Buda::ApiError => e
      Rails.logger.warn("[market_data] order book collection failed for #{market.market_id}: #{e.message}")
      nil
    end
  end
end
