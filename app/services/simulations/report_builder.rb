module Simulations
  # Builds the JSONB execution_details payload persisted with a simulation:
  # per-leg execution data and the assumptions used (fee configuration,
  # book timestamps).
  class ReportBuilder
    def build(result, fee_override: nil)
      evaluation = result.evaluation

      {
        "legs" => leg_details(evaluation),
        "assumptions" => assumptions(result, fee_override),
        "invalid_reason" => evaluation.valid? ? nil : evaluation.invalid_reason.to_s
      }
    end

    private

    def leg_details(evaluation)
      evaluation.steps.zip(evaluation.leg_outcomes).map do |step, outcome|
        next {} if outcome.nil?

        {
          "market_id" => step.market_id,
          "side" => step.side.to_s,
          "from_currency" => step.from_currency,
          "to_currency" => step.to_currency,
          "input_amount" => outcome.input_amount&.to_s,
          "output_amount" => outcome.output_amount&.to_s,
          "fee_amount" => outcome.fee_amount&.to_s,
          "effective_price" => outcome.effective_price&.to_s,
          "slippage" => outcome.slippage&.to_s,
          "levels_consumed" => outcome.levels_consumed
        }
      end
    end

    def assumptions(result, fee_override)
      {
        "fee_override" => fee_override,
        "books" => result.books_used.transform_values { |book| book.captured_at.iso8601 }
      }
    end
  end
end
