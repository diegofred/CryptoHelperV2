# Collects order books for the selected markets over REST, one request per
# market, throttled to respect rate limits.
class CollectOrderBooksJob < ApplicationJob
  queue_as :default

  def perform(collector: nil)
    (collector || MarketData::Collector.new).collect_order_books
  end
end
