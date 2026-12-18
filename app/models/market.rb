class Market < ApplicationRecord
  belongs_to :exchange

  validates :market_id, presence: true, uniqueness: { scope: :exchange_id }
  validates :base_currency, :quote_currency, presence: true
  validates :maker_fee, :taker_fee, :minimum_order_amount,
            numericality: { greater_than_or_equal_to: 0, allow_nil: true }

  scope :active, -> { where(active: true) }
end
