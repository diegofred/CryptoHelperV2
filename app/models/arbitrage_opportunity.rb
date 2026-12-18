class ArbitrageOpportunity < ApplicationRecord
  belongs_to :exchange

  STATUSES = %w[
    profitable
    unprofitable
    expired
    stale_data
    insufficient_liquidity
    invalid_route
  ].freeze

  STRATEGIES = %w[
    triangular
    intra_market_spread
    cross_market
  ].freeze

  validates :strategy, inclusion: { in: STRATEGIES }
  validates :status, inclusion: { in: STATUSES }
  validates :fingerprint, :initial_currency, :detected_at, :last_seen_at, presence: true

  scope :active, -> { where(expired_at: nil) }
  scope :expired, -> { where.not(expired_at: nil) }
  scope :by_roi, -> { order(net_roi: :desc, nulls: :last) }
  scope :recently_seen, -> { order(last_seen_at: :desc) }

  def route_label
    path = cycle["nodes"] || cycle["path"]
    path.join(" → ")
  end
end
