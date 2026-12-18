module Exchanges
  # Normalized market metadata, exchange-agnostic.
  MarketData = Data.define(
    :market_id,
    :base_currency,
    :quote_currency,
    :minimum_order_amount,
    :maker_fee,
    :taker_fee,
    :active
  )
end
