# Collects tickers for all active markets in a single REST request and
# persists one MarketSnapshot per market.
class CollectTickersJob < ApplicationJob
  queue_as :default

  def perform(collector: nil)
    (collector || MarketData::Collector.new).collect_tickers
  end
end
