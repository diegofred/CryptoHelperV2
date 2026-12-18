module Exchanges
  module Buda
    # GET /markets/:id/order_book
    class OrderBook
      def initialize(client: Client.new, normalizer: Normalizer.new)
        @client = client
        @normalizer = normalizer
      end

      def fetch_order_book(market_id)
        payload = @client.get("markets/#{market_id.to_s.downcase}/order_book")
        @normalizer.normalize_order_book(payload.fetch("order_book"), market_id: market_id)
      end
    end
  end
end
