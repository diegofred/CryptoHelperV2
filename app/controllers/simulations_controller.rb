class SimulationsController < ApplicationController
  def index
    @simulations = ArbitrageSimulation.recent.limit(100)
  end

  def new
    @opportunities = ArbitrageOpportunity.active.recently_seen
    @selected = params[:opportunity_id].present? ? ArbitrageOpportunity.find(params[:opportunity_id]) : nil
    default_capital = @selected&.initial_amount || AppSettings.default_simulation_capital
    default_currency = @selected&.initial_currency || AppSettings.default_simulation_currency
    @simulation = ArbitrageSimulation.new(initial_amount: default_capital, initial_currency: default_currency)
  end

  def create
    opportunity = ArbitrageOpportunity.find(params[:arbitrage_opportunity_id])
    capital = BigDecimal(params[:capital].to_s)
    fee_override = params[:fee_override].presence

    @simulation = Simulations::Create.new.call(
      opportunity: opportunity,
      capital: capital,
      fee_override: fee_override
    )
    redirect_to simulation_path(@simulation)
  rescue ActiveRecord::RecordNotFound, ArgumentError, ActiveRecord::RecordInvalid => e
    redirect_to new_simulation_path, alert: "Simulation failed: #{e.message}"
  end

  def show
    @simulation = ArbitrageSimulation.find(params[:id])
    @legs = @simulation.execution_details["legs"] || []
    @assumptions = @simulation.execution_details["assumptions"] || {}
  end
end
