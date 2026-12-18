class OrderBookSnapshot < ApplicationRecord
  belongs_to :market

  validates :captured_at, presence: true

  scope :synchronized, -> { where(synchronized: true) }
  scope :ordered, -> { order(captured_at: :desc) }

  def self.latest_per_market
    select("DISTINCT ON (market_id) *").order(:market_id, captured_at: :desc)
  end

  def self.latest_for(market)
    where(market: market).ordered.first
  end

  # Serializes BigDecimal [price, amount] pairs as string pairs so JSONB
  # round-trips preserve full precision.
  def self.dump_levels(levels)
    levels.map { |price, amount| [ price.to_s("F"), amount.to_s("F") ] }
  end

  def self.from_order_book_data(book_data, market:, synchronized: true)
    new(
      market: market,
      bids: dump_levels(book_data.bids),
      asks: dump_levels(book_data.asks),
      captured_at: book_data.captured_at,
      synchronized: synchronized
    )
  end

  # Returns BigDecimal [price, amount] pairs.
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
