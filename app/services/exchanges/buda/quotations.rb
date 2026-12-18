module Exchanges
  module Buda
    # Normalized quotation from Buda's own order-book pricing engine
    # (POST /markets/:id/quotations). Used to validate the local simulator.
    QuotationData = Data.define(
      :market_id,
      :type,
      :amount,
      :gross_exchanged,
      :fee,
      :net_received,
      :incomplete?
    )

    # Quotation types mapped from our conversion legs:
    # - sell leg (spend base): ask_given_size, amount in base currency
    # - buy leg (spend quote): bid_given_value, amount in quote currency
    class Quotations
      def initialize(client: Client.new)
        @client = client
      end

      def fetch(market_id, type, amount)
        payload = @client.post(
          "markets/#{market_id.to_s.downcase}/quotations",
          { type: type, amount: amount.to_s("F") }
        )
        normalize(payload.fetch("quotation"), market_id: market_id, type: type, amount: amount)
      end

      private

      def normalize(raw, market_id:, type:, amount:)
        # ask_given_size: quote_exchanged is the gross quote received, fee in quote.
        # bid_given_value: base_exchanged is the gross base received, fee in base.
        gross, net =
          if type.start_with?("ask_")
            [ raw.dig("quote_exchanged", 0), raw.dig("quote_balance_change", 0) ]
          else
            [ raw.dig("base_exchanged", 0), raw.dig("base_balance_change", 0) ]
          end

        QuotationData.new(
          market_id: market_id.to_s.upcase,
          type: type,
          amount: amount,
          gross_exchanged: decimal(gross),
          fee: decimal(raw.dig("fee", 0)),
          net_received: decimal(net)&.abs,
          incomplete?: raw["incomplete"] == true
        )
      end

      def decimal(value)
        return if value.nil? || value.to_s.strip.empty?

        BigDecimal(value.to_s)
      end
    end
  end
end
