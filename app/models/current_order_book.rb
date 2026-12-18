class CurrentOrderBook < ApplicationRecord
  belongs_to :market

  validates :captured_at, presence: true

  # Returns the freshest available book per market: the WebSocket-managed
  # current state when it is newer than the latest REST snapshot (e.g.
  # after the market_data process dies, REST snapshots take over).
  def self.latest_per_market
    current = all.index_by(&:market_id)
    fallback = OrderBookSnapshot.latest_per_market.index_by(&:market_id)

    (fallback.keys | current.keys).filter_map do |market_id|
      [ current[market_id], fallback[market_id] ].compact.max_by(&:captured_at)
    end
  end

  def bids_levels
    load_levels(bids)
  end

  def asks_levels
    load_levels(asks)
  end

  private

  def load_levels(levels)
    levels.map { |price, amount| [ BigDecimal(price.to_s), BigDecimal(amount.to_s) ] }
  end
end
