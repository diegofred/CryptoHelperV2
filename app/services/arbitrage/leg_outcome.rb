module Arbitrage
  # Result of simulating one conversion leg.
  LegOutcome = Data.define(
    :valid?,
    :invalid_reason,
    :input_amount,
    :output_amount,
    :gross_output,
    :fee_amount,
    :effective_price,
    :best_price,
    :slippage,
    :levels_consumed
  ) do
    def self.invalid(reason, input_amount: nil)
      new(
        valid?: false, invalid_reason: reason, input_amount: input_amount,
        output_amount: nil, gross_output: nil, fee_amount: nil,
        effective_price: nil, best_price: nil, slippage: nil, levels_consumed: nil
      )
    end

    # Output received per unit of input (input currency -> output currency).
    def rate
      output_amount / input_amount
    end
  end
end
