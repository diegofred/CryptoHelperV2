module SimulationsHelper
  def final_currency_of_simulation
    path = @simulation.arbitrage_opportunity.cycle["nodes"] ||
           @simulation.arbitrage_opportunity.cycle["path"]
    path.last
  end
end
