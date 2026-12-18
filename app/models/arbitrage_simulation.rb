class ArbitrageSimulation < ApplicationRecord
  belongs_to :arbitrage_opportunity

  STATUSES = %w[completed failed].freeze

  validates :initial_currency, presence: true
  validates :initial_amount, numericality: { greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }

  scope :recent, -> { order(created_at: :desc) }

  def route_label
    arbitrage_opportunity.route_label
  end
end
