module Exchanges
  module Buda
    # Converts raw Buda API payloads into exchange-agnostic value objects.
    # Buda represents amounts as [value_string, currency] pairs; everything
    # becomes BigDecimal built from strings.
    class Normalizer
      def normalize_market(raw)
        Exchanges::MarketData.new(
          market_id: raw.fetch("id").upcase,
          base_currency: raw.fetch("base_currency").upcase,
          quote_currency: raw.fetch("quote_currency").upcase,
          minimum_order_amount: decimal(raw.dig("minimum_order_amount", 0)),
          maker_fee: decimal(raw["maker_fee"]),
          taker_fee: decimal(raw["taker_fee"]),
          active: true
        )
      end

      def normalize_ticker(raw)
        Exchanges::TickerData.new(
          market_id: raw.fetch("market_id").upcase,
          last_price: decimal(raw.dig("last_price", 0)),
          best_bid: decimal(raw.dig("max_bid", 0)),
          best_ask: decimal(raw.dig("min_ask", 0)),
          volume: decimal(raw.dig("volume", 0)),
          captured_at: Time.current
        )
      end

      def normalize_order_book(raw, market_id:)
        Exchanges::OrderBookData.new(
          market_id: market_id.to_s.upcase,
          bids: normalize_levels(raw.fetch("bids")),
          asks: normalize_levels(raw.fetch("asks")),
          captured_at: Time.current
        )
      end

      private

      def normalize_levels(levels)
        levels.map { |(price, amount)| [ decimal(price), decimal(amount) ] }
      end

      def decimal(value)
        return if value.nil? || value.to_s.strip.empty?

        BigDecimal(value.to_s)
      end
    end
  end
end
