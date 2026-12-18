class OpportunitiesController < ApplicationController
  def index
    @opportunities = if params[:history]
                       ArbitrageOpportunity.expired.recently_seen.limit(100)
    else
                       ArbitrageOpportunity.active.recently_seen
    end
    @history = params[:history].present?
    @expired_count = ArbitrageOpportunity.expired.count
  end

  def show
    @opportunity = ArbitrageOpportunity.find(params[:id])
    @legs = @opportunity.cycle["legs"] || []
  end
end
