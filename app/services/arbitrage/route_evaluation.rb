module Arbitrage
  # Full evaluation of a conversion route (closed cycle or open path).
  # All monetary values are expressed in the route's starting currency
  # (poc.md §5): per-leg fees are compounded back through the remaining
  # legs at their simulated rates.
  RouteEvaluation = Data.define(
    :strategy,
    :initial_currency,
    :initial_amount,
    :final_currency,
    :final_amount,
    :gross_profit,
    :total_fees,
    :net_profit,
    :net_roi,
    :max_executable_amount,
    :leg_outcomes,
    :steps,
    :valid?,
    :invalid_reason
  ) do
    def self.invalid(strategy:, steps:, reason:)
      new(
        strategy: strategy, initial_currency: nil, initial_amount: nil,
        final_currency: nil, final_amount: nil, gross_profit: nil,
        total_fees: nil, net_profit: nil, net_roi: nil,
        max_executable_amount: nil, leg_outcomes: [], steps: steps,
        valid?: false, invalid_reason: reason
      )
    end
  end
end
