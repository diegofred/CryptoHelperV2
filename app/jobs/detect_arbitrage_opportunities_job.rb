# Recurring detection: builds engine-ready books from the latest persisted
# order book snapshots, applies the freshness gate, runs the arbitrage
# engine and upserts the resulting candidates (poc.md §8).
class DetectArbitrageOpportunitiesJob < ApplicationJob
  queue_as :default

  def perform
    detector = Arbitrage::OpportunityDetector.new
    lifecycle = Arbitrage::OpportunityLifecycle.new

    result = detector.detect(latest_books)
    lifecycle.upsert_candidates(result.candidates)
    result
  end

  private

  # Prefers the WebSocket-managed current state; falls back to the latest
  # REST snapshot per market when the market_data process is not running.
  def latest_books
    CurrentOrderBook.latest_per_market.filter_map do |snapshot|
      market = snapshot.market
      next unless market.active?

      book = Arbitrage::MarketBook.new(
        market_id: market.market_id,
        base_currency: market.base_currency,
        quote_currency: market.quote_currency,
        taker_fee: market.taker_fee,
        minimum_order_amount: market.minimum_order_amount,
        bids: snapshot.bids_levels,
        asks: snapshot.asks_levels
      )
      Arbitrage::StampedBook.new(
        book: book,
        captured_at: snapshot.captured_at,
        synchronized?: snapshot.synchronized?
      )
    end
  end
end
