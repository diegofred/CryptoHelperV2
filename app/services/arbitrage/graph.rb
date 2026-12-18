module Arbitrage
  # Currency conversion graph: nodes are currencies, edges are
  # ConversionSteps. adjacency maps a currency to its outgoing steps.
  Graph = Data.define(:adjacency) do
    def nodes
      adjacency.keys.sort
    end

    def steps_from(currency)
      adjacency.fetch(currency, [])
    end

    def step_between(from_currency, to_currency)
      steps_from(from_currency).find { |step| step.to_currency == to_currency }
    end
  end
end
