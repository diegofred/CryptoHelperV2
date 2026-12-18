module Exchanges
  # Common interface every exchange adapter must implement (poc.md §3).
  # The arbitrage engine depends on this contract, never on exchange-specific
  # API responses.
  class Adapter
    def fetch_markets
      raise NotImplementedError
    end

    def fetch_tickers
      raise NotImplementedError
    end

    def fetch_order_book(_market_id)
      raise NotImplementedError
    end

    def subscribe_order_books(_market_ids)
      raise NotImplementedError, "WebSocket subscriptions are implemented in Slice 5"
    end

    def normalize_market(_raw)
      raise NotImplementedError
    end

    def normalize_order_book(_raw)
      raise NotImplementedError
    end
  end
end
