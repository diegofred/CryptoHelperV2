module Exchanges
  module Buda
    # GET /markets
    class Markets
      def initialize(client: Client.new, normalizer: Normalizer.new)
        @client = client
        @normalizer = normalizer
      end

      def fetch_markets
        payload = @client.get("markets")
        payload.fetch("markets").map { |raw| @normalizer.normalize_market(raw) }
      end
    end
  end
end
