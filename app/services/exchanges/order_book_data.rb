module Exchanges
  # Normalized order book. bids/asks are arrays of [price, amount] BigDecimal
  # pairs, sorted by the exchange's native ordering (bids descending, asks
  # ascending).
  OrderBookData = Data.define(
    :market_id,
    :bids,
    :asks,
    :captured_at
  )
end
