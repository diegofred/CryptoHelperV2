module Simulations
  # Runs a simulation and persists the ArbitrageSimulation record
  # (poc.md §2.4). For closed-cycle opportunities net profit/ROI are
  # expressed in the starting currency; for cross-market (open path)
  # simulations the final amount is in the destination currency and
  # profit metrics stay nil.
  class Create
    def initialize(
      runner: Runner.new,
      report_builder: ReportBuilder.new,
      quotation_validator: QuotationValidator.new
    )
      @runner = runner
      @report_builder = report_builder
      @quotation_validator = quotation_validator
    end

    def call(opportunity:, capital:, fee_override: nil)
      result = @runner.run(opportunity: opportunity, capital: capital, fee_override: fee_override)
      evaluation = result.evaluation

      ArbitrageSimulation.create!(
        arbitrage_opportunity: opportunity,
        initial_currency: opportunity.initial_currency,
        initial_amount: capital,
        final_amount: evaluation.final_amount,
        net_profit: net_profit_for(opportunity, evaluation),
        net_roi: net_roi_for(opportunity, evaluation),
        execution_details: execution_details(result, evaluation, fee_override),
        market_data_timestamp: result.market_data_timestamp,
        status: evaluation.valid? ? "completed" : "failed"
      )
    end

    private

    def execution_details(result, evaluation, fee_override)
      details = @report_builder.build(result, fee_override: fee_override)
      details["quotation_validation"] = quotation_validation(result, evaluation) if evaluation.valid?
      details
    end

    def quotation_validation(result, evaluation)
      @quotation_validator.validate(result.evaluation.steps, evaluation.leg_outcomes)
    end

    def net_profit_for(opportunity, evaluation)
      return nil if opportunity.strategy == "cross_market"

      evaluation.net_profit
    end

    def net_roi_for(opportunity, evaluation)
      return nil if opportunity.strategy == "cross_market"

      evaluation.net_roi
    end
  end
end
