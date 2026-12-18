class MarketsController < ApplicationController
  def index
    @markets = Market.active.order(:market_id).includes(:exchange)
    @snapshots = MarketSnapshot.latest_per_market.includes(:market).index_by { |s| s.market.market_id }
  end
end
