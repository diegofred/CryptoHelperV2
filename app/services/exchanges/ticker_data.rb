module Exchanges
  # Normalized ticker snapshot.
  TickerData = Data.define(
    :market_id,
    :last_price,
    :best_bid,
    :best_ask,
    :volume,
    :captured_at
  )
end
