module Arbitrage
  # Evaluates a route of ConversionSteps against order book levels,
  # producing a RouteEvaluation with all values expressed in the route's
  # starting currency (poc.md §5).
  class ProfitabilityCalculator
    def initialize(simulator: OrderBookSimulator.new)
      @simulator = simulator
    end

    def evaluate(steps, initial_amount, strategy:)
      return RouteEvaluation.invalid(strategy: strategy, steps: steps, reason: :invalid_route) if steps.empty?

      initial_currency = steps.first.from_currency
      leg_outcomes = []
      amount = initial_amount

      steps.each do |step|
        outcome = @simulator.convert(step, amount)
        leg_outcomes << outcome
        unless outcome.valid?
          return RouteEvaluation.invalid(strategy: strategy, steps: steps, reason: outcome.invalid_reason)
        end

        amount = outcome.output_amount
      end

      final_amount = amount
      total_fees = fees_in_initial_currency(steps, leg_outcomes)
      net_profit = final_amount - initial_amount

      RouteEvaluation.new(
        strategy: strategy,
        initial_currency: initial_currency,
        initial_amount: initial_amount,
        final_currency: steps.last.to_currency,
        final_amount: final_amount,
        gross_profit: net_profit + total_fees,
        total_fees: total_fees,
        net_profit: net_profit,
        net_roi: (net_profit / initial_amount) * 100,
        max_executable_amount: max_executable_amount(steps, leg_outcomes),
        leg_outcomes: leg_outcomes,
        steps: steps,
        valid?: true,
        invalid_reason: nil
      )
    end

    private

    # Each leg's fee is charged in that leg's output currency. To express
    # it in the starting currency, compound it through the effective rates
    # of the remaining legs (exact, given the simulated rates).
    def fees_in_initial_currency(steps, leg_outcomes)
      steps.each_with_index.sum do |_, index|
        leg_outcomes[index].fee_amount * subsequent_rate_product(leg_outcomes, index)
      end
    end

    def subsequent_rate_product(leg_outcomes, index)
      leg_outcomes[(index + 1)..].reduce(BigDecimal(1)) { |product, outcome| product * outcome.rate }
    end

    def rate_product_before(leg_outcomes, index)
      leg_outcomes[0...index].reduce(BigDecimal(1)) { |product, outcome| product * outcome.rate }
    end

    # Largest starting amount the route's liquidity can absorb: each leg's
    # fill capacity (in its own input currency) converted back to the
    # starting currency through the preceding legs' simulated rates.
    def max_executable_amount(steps, leg_outcomes)
      steps.each_with_index.filter_map do |step, index|
        capacity = leg_capacity(step)
        next if capacity.nil?

        capacity / rate_product_before(leg_outcomes, index)
      end.min
    end

    def leg_capacity(step)
      if step.side == :sell
        step.levels.reduce(BigDecimal(0)) { |sum, (_, available)| sum + available }
      else
        step.levels.reduce(BigDecimal(0)) { |sum, (price, available)| sum + (price * available) }
      end
    end
  end
end
