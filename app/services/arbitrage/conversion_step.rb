module Arbitrage
  # One directed conversion leg.
  #
  # side :sell — sell `from_currency` (the market's base) into bids,
  #              receiving `to_currency` (the quote).
  # side :buy  — spend `from_currency` (the quote) into asks, receiving
  #              `to_currency` (the base).
  #
  # fee_rate is a fraction (e.g. BigDecimal("0.008") for a 0.8% taker fee)
  # applied to the received amount. minimum_order_amount is expressed in
  # the market's base currency.
  ConversionStep = Data.define(
    :market_id,
    :from_currency,
    :to_currency,
    :side,
    :levels,
    :fee_rate,
    :minimum_order_amount,
    :base_currency
  )
end
