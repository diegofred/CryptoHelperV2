class MarketSnapshot < ApplicationRecord
  belongs_to :market

  validates :captured_at, presence: true

  scope :ordered, -> { order(captured_at: :desc) }

  # Latest snapshot per market (DISTINCT ON requires PostgreSQL).
  def self.latest_per_market
    select("DISTINCT ON (market_id) *").order(:market_id, captured_at: :desc)
  end

  def self.latest_for(market)
    where(market: market).ordered.first
  end

  def self.from_ticker_data(ticker_data, market:)
    new(
      market: market,
      best_bid: ticker_data.best_bid,
      best_ask: ticker_data.best_ask,
      last_price: ticker_data.last_price,
      volume: ticker_data.volume,
      captured_at: ticker_data.captured_at
    )
  end

  def spread
    return if best_bid.nil? || best_ask.nil?

    best_ask - best_bid
  end

  def spread_percentage
    return if best_bid.nil? || best_bid.zero?

    (spread / best_bid) * 100
  end
end
