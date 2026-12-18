module Arbitrage
  # A closed conversion cycle: nodes[i] --steps[i]--> nodes[i + 1], with
  # nodes.last converting back to nodes.first.
  Cycle = Data.define(:nodes, :steps) do
    def initial_currency
      nodes.first
    end
  end
end
