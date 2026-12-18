module Arbitrage
  # Simulates executing a conversion against an order book by consuming
  # price levels (poc.md §5):
  # - :sell walks bids from the best (highest) price down.
  # - :buy walks asks from the best (lowest) price up, spending quote
  #   currency.
  # The taker fee is applied to the received amount. Slippage is the
  # relative distance between the effective (volume-weighted) execution
  # price and the best quoted price.
  class OrderBookSimulator
    def convert(step, input_amount)
      return LegOutcome.invalid(:empty_order_book, input_amount: input_amount) if step.levels.empty?

      outcome =
        if step.side == :sell
          simulate_sell(step, input_amount)
        else
          simulate_buy(step, input_amount)
        end

      return outcome unless outcome.valid?
      return LegOutcome.invalid(:below_minimum_order, input_amount: input_amount) if below_minimum_order?(step, outcome)

      outcome
    end

    # Top-of-book rate (output currency per unit of input currency),
    # fee-adjusted. Used for screening comparisons where depth is not
    # relevant and minimum order sizes do not apply.
    def marginal_rate(step)
      best = step.levels.first&.first
      return if best.nil? || best.zero?

      if step.side == :sell
        best * (1 - step.fee_rate)
      else
        (1 / best) * (1 - step.fee_rate)
      end
    end

    private

    def simulate_sell(step, input_amount)
      remaining = input_amount
      gross_output = BigDecimal(0)
      levels_consumed = 0

      step.levels.each do |price, available|
        break if remaining.zero?

        fill = [ remaining, available ].min
        gross_output += fill * price
        remaining -= fill
        levels_consumed += 1
      end

      return LegOutcome.invalid(:insufficient_liquidity, input_amount: input_amount) if remaining.positive?

      fee_amount = gross_output * step.fee_rate
      effective_price = gross_output / input_amount
      best_price = step.levels.first.first

      LegOutcome.new(
        valid?: true, invalid_reason: nil,
        input_amount: input_amount,
        output_amount: gross_output - fee_amount,
        gross_output: gross_output,
        fee_amount: fee_amount,
        effective_price: effective_price,
        best_price: best_price,
        slippage: (best_price - effective_price) / best_price,
        levels_consumed: levels_consumed
      )
    end

    def simulate_buy(step, input_amount)
      remaining_quote = input_amount
      gross_output = BigDecimal(0)
      spent = BigDecimal(0)
      levels_consumed = 0

      step.levels.each do |price, available|
        break if remaining_quote.zero?

        level_cost = price * available
        if level_cost <= remaining_quote
          gross_output += available
          spent += level_cost
          remaining_quote -= level_cost
        else
          gross_output += remaining_quote / price
          spent += remaining_quote
          remaining_quote = BigDecimal(0)
        end
        levels_consumed += 1
      end

      return LegOutcome.invalid(:insufficient_liquidity, input_amount: input_amount) if remaining_quote.positive?

      fee_amount = gross_output * step.fee_rate
      effective_price = spent / gross_output
      best_price = step.levels.first.first

      LegOutcome.new(
        valid?: true, invalid_reason: nil,
        input_amount: input_amount,
        output_amount: gross_output - fee_amount,
        gross_output: gross_output,
        fee_amount: fee_amount,
        effective_price: effective_price,
        best_price: best_price,
        slippage: (effective_price - best_price) / best_price,
        levels_consumed: levels_consumed
      )
    end

    def below_minimum_order?(step, outcome)
      minimum = step.minimum_order_amount
      return false if minimum.nil?

      if step.side == :sell
        outcome.input_amount < minimum
      else
        outcome.gross_output < minimum
      end
    end
  end
end
