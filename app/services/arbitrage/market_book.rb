module Arbitrage
  # A market's current order book in engine-ready form. Pure data: no
  # ActiveRecord, no exchange specifics. Levels are BigDecimal
  # [price, amount] pairs (bids descending, asks ascending).
  MarketBook = Data.define(
    :market_id,
    :base_currency,
    :quote_currency,
    :taker_fee,
    :minimum_order_amount,
    :bids,
    :asks
  )
end
