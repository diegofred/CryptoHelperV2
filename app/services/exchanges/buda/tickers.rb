module Exchanges
  module Buda
    # GET /markets/tickers (all) and GET /markets/:id/ticker (single)
    class Tickers
      def initialize(client: Client.new, normalizer: Normalizer.new)
        @client = client
        @normalizer = normalizer
      end

      def fetch_tickers
        payload = @client.get("markets/tickers")
        payload.fetch("tickers").map { |raw| @normalizer.normalize_ticker(raw) }
      end

      def fetch_ticker(market_id)
        payload = @client.get("markets/#{market_id.to_s.downcase}/ticker")
        @normalizer.normalize_ticker(payload.fetch("ticker"))
      end
    end
  end
end
