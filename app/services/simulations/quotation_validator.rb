module Simulations
  # Validates the local simulator against Buda's own quotation engine
  # (docs/raw.md §4.1): for each executed leg, requests the equivalent
  # quotation from Buda and compares the net received amounts.
  # Network failures degrade gracefully — validation is best-effort.
  class QuotationValidator
    def initialize(quotations: Exchanges::Buda::Quotations.new)
      @quotations = quotations
    end

    def validate(steps, leg_outcomes)
      steps.zip(leg_outcomes).map { |step, outcome| validate_leg(step, outcome) }
    end

    private

    def validate_leg(step, outcome)
      quotation = @quotations.fetch(step.market_id, quotation_type(step), outcome.input_amount)

      {
        "market_id" => step.market_id,
        "side" => step.side.to_s,
        "quotation_type" => quotation.type,
        "amount" => outcome.input_amount.to_s,
        "simulated_output" => outcome.output_amount.to_s,
        "buda_output" => quotation.net_received.to_s,
        "delta_percentage" => delta_percentage(quotation.net_received, outcome.output_amount).to_s,
        "incomplete" => quotation.incomplete?
      }
    rescue Exchanges::Buda::ApiError => e
      { "market_id" => step.market_id, "side" => step.side.to_s, "error" => e.message }
    end

    def quotation_type(step)
      if step.side == :sell
        "ask_given_size"
      else
        "bid_given_value"
      end
    end

    def delta_percentage(buda_output, simulated_output)
      return BigDecimal(0) if buda_output.nil? || buda_output.zero?

      ((simulated_output - buda_output) / buda_output) * 100
    end
  end
end
