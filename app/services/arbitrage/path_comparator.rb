module Arbitrage
  # Cross-market comparison between a direct conversion (one leg) and an
  # indirect route (two legs) between the same currencies (poc.md §2.2B).
  # Rates are fee-adjusted top-of-book marginal rates (to-currency per
  # from-currency); the advantage says how much more `to` currency the
  # indirect route yields per unit of `from` currency.
  CrossMarketComparison = Data.define(
    :from_currency,
    :to_currency,
    :direct_market_id,
    :direct_rate,
    :indirect_rate,
    :indirect_steps,
    :advantage_percentage
  )

  class PathComparator
    def initialize(simulator: OrderBookSimulator.new)
      @simulator = simulator
    end

    def compare(graph, from_currency, to_currency)
      direct = graph.step_between(from_currency, to_currency)
      return [] unless direct

      direct_rate = @simulator.marginal_rate(direct)
      return [] if direct_rate.nil?

      indirect_candidates(graph, from_currency, to_currency).filter_map do |steps|
        rates = steps.map { |step| @simulator.marginal_rate(step) }
        next if rates.any?(&:nil?)

        indirect_rate = rates.reduce(BigDecimal(1)) { |product, rate| product * rate }
        next if indirect_rate.zero?

        CrossMarketComparison.new(
          from_currency: from_currency,
          to_currency: to_currency,
          direct_market_id: direct.market_id,
          direct_rate: direct_rate,
          indirect_rate: indirect_rate,
          indirect_steps: steps,
          advantage_percentage: ((indirect_rate - direct_rate) / direct_rate) * 100
        )
      end
    end

    private

    def indirect_candidates(graph, from_currency, to_currency)
      graph.steps_from(from_currency).flat_map do |first|
        graph.steps_from(first.to_currency).filter_map do |second|
          next unless second.to_currency == to_currency
          next if first.to_currency == from_currency || first.to_currency == to_currency
          next if second.market_id == first.market_id

          [ first, second ]
        end
      end
    end
  end
end
