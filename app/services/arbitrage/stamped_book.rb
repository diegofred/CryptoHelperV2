module Arbitrage
  # A market book paired with its data timestamps, for freshness gating.
  StampedBook = Data.define(:book, :captured_at, :synchronized?)
end
