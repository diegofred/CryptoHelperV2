module Exchanges
  module Buda
    # Buda.com adapter implementing the common Exchanges::Adapter interface.
    class Adapter < Exchanges::Adapter
      def initialize(markets: nil, tickers: nil, order_book: nil)
        @markets = markets || Markets.new
        @tickers = tickers || Tickers.new
        @order_book_service = order_book || OrderBook.new
        @normalizer = Normalizer.new
      end

      def fetch_markets
        @markets.fetch_markets
      end

      def fetch_tickers
        @tickers.fetch_tickers
      end

      def fetch_ticker(market_id)
        @tickers.fetch_ticker(market_id)
      end

      def fetch_order_book(market_id)
        @order_book_service.fetch_order_book(market_id)
      end

      def normalize_market(raw)
        @normalizer.normalize_market(raw)
      end

      def normalize_order_book(raw, market_id:)
        @normalizer.normalize_order_book(raw, market_id: market_id)
      end
    end
  end
end
