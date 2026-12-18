# Deterministic fixtures for arbitrage engine specs (poc.md §12).
module ArbitrageFixtures
  def levels(pairs)
    pairs.map { |price, amount| [ d(price), d(amount) ] }
  end

  def book(market_id:, base:, quote:, bids:, asks:, taker_fee: "0", min_order: nil)
    Arbitrage::MarketBook.new(
      market_id: market_id,
      base_currency: base,
      quote_currency: quote,
      taker_fee: d(taker_fee),
      minimum_order_amount: min_order && d(min_order),
      bids: levels(bids),
      asks: levels(asks)
    )
  end

  # Three-market fixture. The cycle BTC -> CLP -> ETH -> BTC is profitable
  # (~3.89% gross without fees); the reverse direction loses money.
  def triangular_books
    [
      book(
        market_id: "BTC-CLP", base: "BTC", quote: "CLP",
        bids: [ [ "105000", "100" ] ], asks: [ [ "105100", "100" ] ]
      ),
      book(
        market_id: "ETH-CLP", base: "ETH", quote: "CLP",
        bids: [ [ "18900", "1000" ] ], asks: [ [ "19000", "1000" ] ]
      ),
      book(
        market_id: "ETH-BTC", base: "ETH", quote: "BTC",
        bids: [ [ "0.188", "100" ] ], asks: [ [ "0.19", "100" ] ]
      )
    ]
  end

  def triangular_graph
    Arbitrage::GraphBuilder.new.build(triangular_books)
  end
end

RSpec.configure { |config| config.include ArbitrageFixtures }
